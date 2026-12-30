#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

export PATH="/usr/local/bin:/usr/lib64/openmpi/bin:${PATH}"
export LD_LIBRARY_PATH="/usr/local/lib:/usr/lib64/openmpi/lib:${LD_LIBRARY_PATH:-}"
export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"
export LC_ALL=C

REFINE_BIN="relion_refine"
REFINE_MPI_BIN="relion_refine_mpi"
MASK_BIN="relion_mask_create"
IMAGE_BIN="relion_image_handler"
PROJECT_BIN="relion_project"
WORK_DIR=""
CHILD_PID=""

cleanup() {
    if [[ -n "${CHILD_PID}" ]]; then
        kill "${CHILD_PID}" 2>/dev/null
        wait "${CHILD_PID}" 2>/dev/null
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

# Upstream tag 5.1.1 still declares RELION_SHORT_VERSION "5.1.0" in
# src/macros.h, so binaries built from that tag report exactly 5.1.0.
# The release-specific test below additionally verifies that the built
# binary set matches 5.1.1, so a 5.1.0 build cannot pass for release 5.1.1.
reported_version_for_release() {
    case "${1}" in
        5.1.1)
            printf '%s' "5.1.0"
            ;;
        *)
            printf '%s' "${1}"
            ;;
    esac
}

run_bounded() {
    local limit="$1"
    local dir="$2"
    local pid rc start
    shift 2

    : >"${dir}/cmd.log"
    ( cd "${dir}" && exec "$@" ) >"${dir}/cmd.log" 2>&1 &
    pid=$!
    CHILD_PID="${pid}"
    start=${SECONDS}
    while kill -0 "${pid}" 2>/dev/null; do
        if (( SECONDS - start >= limit )); then
            kill "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null
            CHILD_PID=""
            printf 'TIMEOUT after %ss: %s\n' "${limit}" "$*" >>"${dir}/cmd.log"
            return 124
        fi
        sleep 0.2
    done
    wait "${pid}"
    rc=$?
    CHILD_PID=""
    return "${rc}"
}

test_version() {
    local output rc actual expected_reported removed_bin

    if ! command -v "${REFINE_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${REFINE_BIN}" >&2
        return 1
    fi

    if output="$("${REFINE_BIN}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --version exited %s: %s\n' \
            "${REFINE_BIN}" "${rc}" "${output}" >&2
        return 1
    fi

    actual="$(printf '%s\n' "${output}" | sed -n 's/^RELION version: *//p' | sed 's/[[:space:]]*$//')"
    if [[ -z "${actual}" ]]; then
        printf 'FAIL: RELION version line missing from output\n%s\n' "${output}" >&2
        return 1
    fi

    expected_reported="$(reported_version_for_release "${EXPECTED_VERSION}")"
    if [[ "${actual}" != "${expected_reported}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> (release %s) actual=<%s>\n' \
            "${expected_reported}" "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    if [[ "${EXPECTED_VERSION}" == "5.1.1" ]]; then
        for removed_bin in \
            relion_tomo_fit_blobs_3d \
            relion_tomo_delete_blobs \
            relion_tomo_sample_manifold \
            relion_delete_blobs_2d; do
            if command -v "${removed_bin}" >/dev/null 2>&1; then
                printf 'FAIL: 5.1.1-specific check: removed spherical-harmonics program is present: %s\n' \
                    "${removed_bin}" >&2
                return 1
            fi
        done
        printf 'PASS: exact RELION version %s for release %s and 5.1.1 removed-program set verified\n' \
            "${actual}" "${EXPECTED_VERSION}"
    else
        printf 'PASS: exact RELION version: %s\n' "${actual}"
    fi
    return 0
}

test_mask_create_and_read() {
    local mask_dir output rc stats_line minval maxval avg frac thousandths
    mask_dir="${WORK_DIR}/mask"

    mkdir -p "${mask_dir}"

    if ( cd "${mask_dir}" && \
         "${MASK_BIN}" --denovo --box_size 32 --inner_radius 8 \
             --outer_radius 10 --angpix 1 --o mask.mrc ) \
             >"${mask_dir}/mask_create.out" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: %s exited %s\n' "${MASK_BIN}" "${rc}" >&2
        tail -n 40 "${mask_dir}/mask_create.out" >&2
        return 1
    fi

    if [[ ! -s "${mask_dir}/mask.mrc" ]]; then
        printf 'FAIL: %s did not produce non-empty mask.mrc\n' "${MASK_BIN}" >&2
        tail -n 40 "${mask_dir}/mask_create.out" >&2
        return 1
    fi

    if ! grep -Fq 'Done creating mask! Written out: mask.mrc' \
        "${mask_dir}/mask_create.out"; then
        printf 'FAIL: %s output lacks completion message\n' "${MASK_BIN}" >&2
        tail -n 40 "${mask_dir}/mask_create.out" >&2
        return 1
    fi

    if output="$( cd "${mask_dir}" && \
                  "${IMAGE_BIN}" --i mask.mrc --stats 2>&1 )"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --stats exited %s: %s\n' \
            "${IMAGE_BIN}" "${rc}" "${output}" >&2
        return 1
    fi

    stats_line="$(printf '%s\n' "${output}" | \
        grep -F 'mask.mrc : (x,y,z,n)= 32 x 32 x 32 x 1')"
    if [[ -z "${stats_line}" ]]; then
        printf 'FAIL: mask readback did not report 32x32x32 mask dimensions\n%s\n' \
            "${output}" >&2
        return 1
    fi

    minval="$(printf '%s\n' "${stats_line}" | \
        sed -n 's/.* minval= \([^ ]*\) maxval= \([^;]*\);.*/\1/p')"
    maxval="$(printf '%s\n' "${stats_line}" | \
        sed -n 's/.* minval= \([^ ]*\) maxval= \([^;]*\);.*/\2/p')"
    avg="$(printf '%s\n' "${stats_line}" | \
        sed -n 's/.* avg= \([^ ]*\) stddev= .*/\1/p')"
    if [[ "${minval}" != "0" || "${maxval}" != "1" ]]; then
        printf 'FAIL: mask value range mismatch: expected minval=0 maxval=1, got minval=<%s> maxval=<%s>\n' \
            "${minval}" "${maxval}" >&2
        return 1
    fi

    if [[ ! "${avg}" =~ ^0\.([0-9]+)$ ]]; then
        printf 'FAIL: unable to parse mask average value: <%s>\n' "${avg}" >&2
        return 1
    fi
    frac="$(printf '%s000' "${avg#0.}")"
    thousandths=$((10#${frac:0:3}))
    if (( thousandths < 45 || thousandths > 85 )); then
        printf 'FAIL: mask shell fill fraction mismatch: expected outer-radius-8-to-10 shell (~0.062 of box), got avg=<%s>\n' \
            "${avg}" >&2
        return 1
    fi

    if ( cd "${mask_dir}" && \
         "${IMAGE_BIN}" --i mask.mrc --o mask_center.mrc --new_box 2 ) \
         >"${mask_dir}/crop.out" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: %s --new_box 2 exited %s\n' "${IMAGE_BIN}" "${rc}" >&2
        tail -n 40 "${mask_dir}/crop.out" >&2
        return 1
    fi

    if [[ ! -s "${mask_dir}/mask_center.mrc" ]]; then
        printf 'FAIL: %s --new_box did not produce non-empty mask_center.mrc\n' \
            "${IMAGE_BIN}" >&2
        tail -n 40 "${mask_dir}/crop.out" >&2
        return 1
    fi

    if output="$( cd "${mask_dir}" && \
                  "${IMAGE_BIN}" --i mask_center.mrc --stats 2>&1 )"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --stats on center crop exited %s: %s\n' \
            "${IMAGE_BIN}" "${rc}" "${output}" >&2
        return 1
    fi

    stats_line="$(printf '%s\n' "${output}" | \
        grep -F 'mask_center.mrc : (x,y,z,n)= 2 x 2 x 2 x 1')"
    if [[ -z "${stats_line}" ]]; then
        printf 'FAIL: center crop readback did not report 2x2x2 dimensions\n%s\n' \
            "${output}" >&2
        return 1
    fi
    minval="$(printf '%s\n' "${stats_line}" | \
        sed -n 's/.* minval= \([^ ]*\) maxval= \([^;]*\);.*/\1/p')"
    maxval="$(printf '%s\n' "${stats_line}" | \
        sed -n 's/.* minval= \([^ ]*\) maxval= \([^;]*\);.*/\2/p')"
    if [[ "${minval}" != "0" || "${maxval}" != "0" ]]; then
        printf 'FAIL: center crop of inner_radius=8 shell should be all zero, got minval=<%s> maxval=<%s>\n' \
            "${minval}" "${maxval}" >&2
        return 1
    fi

    printf 'PASS: relion_mask_create wrote spherical shell mask (32x32x32 minval=0 maxval=1 avg=%s) and center crop verified inner radius\n' \
        "${avg}"
    return 0
}

test_refinement_and_mpi() {
    local refine_dir output rc count
    refine_dir="${WORK_DIR}/refine"
    mkdir -p "${refine_dir}"

    if ( cd "${refine_dir}" && \
         "${MASK_BIN}" --denovo --box_size 32 --inner_radius 0 \
             --outer_radius 10 --angpix 1 --o ref.mrc ) \
             >"${refine_dir}/ref_create.out" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: %s reference creation exited %s\n' "${MASK_BIN}" "${rc}" >&2
        tail -n 40 "${refine_dir}/ref_create.out" >&2
        return 1
    fi
    if [[ ! -s "${refine_dir}/ref.mrc" ]]; then
        printf 'FAIL: reference volume ref.mrc was not created\n' >&2
        tail -n 40 "${refine_dir}/ref_create.out" >&2
        return 1
    fi

    if run_bounded 120 "${refine_dir}" "${PROJECT_BIN}" \
        --i ref.mrc --o particles --nr_uniform 12 --angpix 1 --pad 2 \
        --add_noise --white_noise 0.05; then
        :
    else
        rc=$?
        printf 'FAIL: %s projection exited %s\n' "${PROJECT_BIN}" "${rc}" >&2
        tail -n 60 "${refine_dir}/cmd.log" >&2
        return 1
    fi
    if [[ ! -s "${refine_dir}/particles.mrcs" || ! -s "${refine_dir}/particles.star" ]]; then
        printf 'FAIL: %s did not produce particles.mrcs and particles.star\n' \
            "${PROJECT_BIN}" >&2
        tail -n 60 "${refine_dir}/cmd.log" >&2
        return 1
    fi
    if ! grep -Fq 'Done writing 12 images in particles.star' \
        "${refine_dir}/cmd.log"; then
        printf 'FAIL: %s did not report writing 12 projected particles\n' \
            "${PROJECT_BIN}" >&2
        tail -n 60 "${refine_dir}/cmd.log" >&2
        return 1
    fi

    if run_bounded 180 "${refine_dir}" "${REFINE_BIN}" \
        --i particles.star --o ./run --iter 1 --K 2 \
        --psi_step 90 --offset_range 2 --offset_step 2 \
        --oversampling 0 --particle_diameter 20 --dont_check_norm \
        --j 1 --random_seed 1; then
        :
    else
        rc=$?
        printf 'FAIL: %s refinement exited %s\n' "${REFINE_BIN}" "${rc}" >&2
        tail -n 80 "${refine_dir}/cmd.log" >&2
        return 1
    fi
    if [[ ! -s "${refine_dir}/run_it001_classes.mrcs" || \
          ! -s "${refine_dir}/run_it001_model.star" || \
          ! -s "${refine_dir}/run_it001_optimiser.star" ]]; then
        printf 'FAIL: %s did not write iteration 1 class averages/model/optimiser outputs\n' \
            "${REFINE_BIN}" >&2
        tail -n 80 "${refine_dir}/cmd.log" >&2
        return 1
    fi
    if ! grep -Fq 'data_model_classes' "${refine_dir}/run_it001_model.star"; then
        printf 'FAIL: refinement model star lacks model_classes table\n' >&2
        tail -n 40 "${refine_dir}/run_it001_model.star" >&2
        return 1
    fi
    if ! output="$( cd "${refine_dir}" && \
                    "${IMAGE_BIN}" --i run_it001_classes.mrcs --stats 2>&1 )"; then
        rc=$?
        printf 'FAIL: reading refinement class averages exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    count="$(printf '%s\n' "${output}" | \
        grep -cF '(x,y,z,n)= 32 x 32 x 1 x 1')"
    if [[ "${count}" != "2" ]]; then
        printf 'FAIL: expected 2 32x32 class averages, found %s\n%s\n' \
            "${count}" "${output}" >&2
        return 1
    fi

    if run_bounded 180 "${refine_dir}" mpirun --oversubscribe -np 2 \
        "${REFINE_MPI_BIN}" --i particles.star --o ./run_mpi --iter 1 --K 2 \
        --psi_step 90 --offset_range 2 --offset_step 2 \
        --oversampling 0 --particle_diameter 20 --dont_check_norm \
        --j 1 --random_seed 1; then
        :
    else
        rc=$?
        printf 'FAIL: mpirun relion_refine_mpi refinement exited %s\n' "${rc}" >&2
        tail -n 100 "${refine_dir}/cmd.log" >&2
        return 1
    fi
    if [[ ! -s "${refine_dir}/run_mpi_it001_classes.mrcs" || \
          ! -s "${refine_dir}/run_mpi_it001_model.star" || \
          ! -s "${refine_dir}/run_mpi_it001_optimiser.star" ]]; then
        printf 'FAIL: MPI refinement did not write iteration 1 class averages/model/optimiser outputs\n' >&2
        tail -n 100 "${refine_dir}/cmd.log" >&2
        return 1
    fi
    if ! output="$( cd "${refine_dir}" && \
                    "${IMAGE_BIN}" --i run_mpi_it001_classes.mrcs --stats 2>&1 )"; then
        rc=$?
        printf 'FAIL: reading MPI refinement class averages exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    count="$(printf '%s\n' "${output}" | \
        grep -cF '(x,y,z,n)= 32 x 32 x 1 x 1')"
    if [[ "${count}" != "2" ]]; then
        printf 'FAIL: expected 2 32x32 MPI class averages, found %s\n%s\n' \
            "${count}" "${output}" >&2
        return 1
    fi

    printf 'PASS: relion_refine and 2-rank relion_refine_mpi completed a real 2D refinement iteration with class averages\n'
    return 0
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/relion-test.XXXXXX")"

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_mask_create_and_read; then
        failures=$((failures + 1))
    fi
    if ! test_refinement_and_mpi; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
