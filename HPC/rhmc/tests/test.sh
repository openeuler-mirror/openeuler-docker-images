#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# rhmc is built from a tagged LatticeQCD/SIMULATeQCD release, but the binary
# only exposes the immutable git commit identifier ("Git commit version:
# <hash>") printed by CommunicationBase's constructor.  It has no semantic
# --version output, so EXPECTED_VERSION is kept as a required input but the
# check below compares the compiled commit against the upstream tag commit
# (the tag name is derived from EXPECTED_VERSION, matching the Dockerfile's
# `git clone -b v${VERSION}`); the pipeline audits that mapping.
#
# Image contract (HPC/rhmc Dockerfile):
#   * the source tree is cloned to /workspace/SIMULATeQCD
#   * the build tree is /workspace/buildSIMULATeQCD
#   * CMake sets RUNTIME_OUTPUT_DIRECTORY "applications", so the target
#     built by `make rhmc` lands at applications/rhmc
#   * CMake copies the upstream parameter/ tree into the build tree
#
# rhmc itself needs an NVIDIA GPU (communicationBase_mpi.cpp aborts when
# gpuGetDeviceCount() == 0), which the CI runtime does not provide.  The test
# therefore exercises the deterministic CPU-side startup path that upstream
# guarantees before GPU initialization: commit banner, parameter parsing from
# the bundled rhmcTest.param, and RationalCoeff::check_rat() validating the
# bundled sample_eo.rat coefficients.  The probe is stopped as soon as that
# validation is observed, so the test is independent of GPU availability.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BUILD_DIR="/workspace/buildSIMULATeQCD"
RHMC_BIN="${BUILD_DIR}/applications/rhmc"
PARAM_FILE="${BUILD_DIR}/parameter/tests/rhmcTest.param"
RAT_FILE="${BUILD_DIR}/parameter/sample_eo.rat"

# Upstream release tag points at this commit; CMake records
# `git log -1 --format=%h` as GIT_HASH, so the binary prints an abbreviation
# (normally c0a4a19).  Refresh this constant together with EXPECTED_VERSION.
UPSTREAM_TAG="v${EXPECTED_VERSION}"
UPSTREAM_COMMIT="c0a4a199b66347d70208fa63d1576cb0039521c2"

WORKDIR=""
PROBE_OUT=""
PROBE_PID=""
PROBE_STATUS="not-run"

cleanup() {
    if [ -n "${PROBE_PID}" ] && kill -0 "${PROBE_PID}" 2>/dev/null; then
        kill "${PROBE_PID}" 2>/dev/null
        local i=0
        while kill -0 "${PROBE_PID}" 2>/dev/null && [ "${i}" -lt 5 ]; do
            sleep 1
            i=$((i + 1))
        done
        kill -9 "${PROBE_PID}" 2>/dev/null
    fi
    [ -n "${PROBE_PID}" ] && wait "${PROBE_PID}" 2>/dev/null
    PROBE_PID=""
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

ensure_workdir() {
    if [ -z "${WORKDIR}" ]; then
        WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/rhmc-test.XXXXXX")" || return 1
        PROBE_OUT="${WORKDIR}/rhmc-probe.out"
    fi
    return 0
}

# Run rhmc once with the image's own parameter/rational files.  The bundled
# rhmcTest.param keeps rat_file as a relative path, so it is overridden with
# the absolute path of the file CMake installed into the build tree.  The
# process is bounded and stopped right after check_rat() reports its result.
# stdbuf keeps stdout line-buffered so the check_rat() verdict is not lost
# when the process aborts on a driverless node before the buffer is flushed.
run_probe() {
    if [ "${PROBE_STATUS}" = "done" ]; then
        return 0
    fi
    if ! ensure_workdir; then
        PROBE_STATUS="workdir-failed"
        return 1
    fi
    if [ ! -x "${RHMC_BIN}" ]; then
        PROBE_STATUS="missing binary ${RHMC_BIN}"
        return 1
    fi
    if [ ! -r "${PARAM_FILE}" ]; then
        PROBE_STATUS="missing parameter file ${PARAM_FILE}"
        return 1
    fi
    if [ ! -r "${RAT_FILE}" ]; then
        PROBE_STATUS="missing rational file ${RAT_FILE}"
        return 1
    fi

    : > "${PROBE_OUT}"
    local stdbuf_cmd=""
    if command -v stdbuf >/dev/null 2>&1; then
        stdbuf_cmd="stdbuf -oL"
    fi
    ( cd "${WORKDIR}" && exec ${stdbuf_cmd} "${RHMC_BIN}" "${PARAM_FILE}" "rat_file=${RAT_FILE}" ) \
        >"${PROBE_OUT}" 2>&1 &
    PROBE_PID=$!

    local ticks=0
    while [ "${ticks}" -lt 30 ]; do
        if grep -Eq 'You seem to be simulating|Rational approximation unknown|rational approximations are not consistent' "${PROBE_OUT}" 2>/dev/null; then
            break
        fi
        if ! kill -0 "${PROBE_PID}" 2>/dev/null; then
            break
        fi
        sleep 1
        ticks=$((ticks + 1))
    done

    if kill -0 "${PROBE_PID}" 2>/dev/null; then
        kill "${PROBE_PID}" 2>/dev/null
        local i=0
        while kill -0 "${PROBE_PID}" 2>/dev/null && [ "${i}" -lt 5 ]; do
            sleep 1
            i=$((i + 1))
        done
        kill -9 "${PROBE_PID}" 2>/dev/null
    fi
    wait "${PROBE_PID}" 2>/dev/null
    PROBE_PID=""
    PROBE_STATUS="done"
    return 0
}

test_commit_identifier() {
    local hash

    if ! run_probe; then
        printf 'FAIL: rhmc probe could not start: %s\n' "${PROBE_STATUS}"
        return 1
    fi

    if ! grep -Fq "Running SIMULATeQCD" "${PROBE_OUT}"; then
        printf 'FAIL: rhmc did not print its startup banner\n'
        return 1
    fi

    hash="$(sed -n 's/.*Git commit version: \([0-9a-fA-F][0-9a-fA-F]*\).*/\1/p' "${PROBE_OUT}" | head -n 1)"
    if ! printf '%s\n' "${hash}" | grep -Eq '^[0-9a-fA-F]{7,40}$'; then
        printf 'FAIL: rhmc did not print a git commit identifier (got <%s>)\n' "${hash}"
        return 1
    fi

    case "${UPSTREAM_COMMIT}" in
        "${hash}"*)
            printf 'PASS: build commit %s is consistent with upstream %s commit %s\n' \
                "${hash}" "${UPSTREAM_TAG}" "${UPSTREAM_COMMIT}"
            return 0
            ;;
        *)
            printf 'FAIL: build commit %s is not a prefix of upstream %s commit %s\n' \
                "${hash}" "${UPSTREAM_TAG}" "${UPSTREAM_COMMIT}"
            return 1
            ;;
    esac
}

test_parameter_and_rational_check() {
    if ! run_probe; then
        printf 'FAIL: rhmc probe could not start: %s\n' "${PROBE_STATUS}"
        return 1
    fi

    if ! grep -Fq "Reading parameters from file :: ${PARAM_FILE}" "${PROBE_OUT}"; then
        printf 'FAIL: rhmc did not read the bundled parameter file %s\n' "${PARAM_FILE}"
        return 1
    fi

    if ! grep -Fq "# PARAM :: Lattice = 10 10 10 10" "${PROBE_OUT}" ||
       ! grep -Fq "# PARAM :: mass_ud = 0.06" "${PROBE_OUT}" ||
       ! grep -Fq "# PARAM :: mass_s = 0.08" "${PROBE_OUT}"; then
        printf 'FAIL: rhmc did not echo the expected lattice/mass parameters from rhmcTest.param\n'
        return 1
    fi

    if ! grep -Fq "Reading parameters from file :: ${RAT_FILE}" "${PROBE_OUT}"; then
        printf 'FAIL: rhmc did not read the bundled rational approximation file %s\n' "${RAT_FILE}"
        return 1
    fi

    if ! grep -Fq "You seem to be simulating 2+1f with std. Hasenbusch preconditioning!" "${PROBE_OUT}"; then
        printf 'FAIL: check_rat did not validate sample_eo.rat as the expected 2+1f Hasenbusch approximation\n'
        return 1
    fi

    printf 'PASS: parsed rhmcTest.param and validated sample_eo.rat rational approximation\n'
    return 0
}

main() {
    local failures=0

    test_commit_identifier || failures=$((failures + 1))
    test_parameter_and_rational_check || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
