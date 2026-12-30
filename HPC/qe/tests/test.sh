#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PW_BIN="pw.x"
PSEUDO_FILE="Si_r.upf"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

write_scf_input() {
    local input_path="$1"
    local prefix="$2"
    local outdir="$3"
    local kpoints="$4"
    local conv_thr="$5"

    cat > "${input_path}" <<EOF
&control
    calculation = 'scf'
    restart_mode = 'from_scratch'
    prefix = '${prefix}'
    outdir = '${outdir}'
    max_seconds = 120
/
&system
    ibrav = 2
    celldm(1) = 10.20
    nat = 2
    ntyp = 1
    ecutwfc = 30.0
    ecutrho = 120.0
/
&electrons
    conv_thr = ${conv_thr}
    mixing_beta = 0.7
/
ATOMIC_SPECIES
 Si 28.086 ${PSEUDO_FILE}
ATOMIC_POSITIONS alat
 Si 0.00 0.00 0.00
 Si 0.25 0.25 0.25
K_POINTS automatic
 ${kpoints}
EOF
}

test_version() {
    local run_dir="${WORK_DIR}/version"
    local outdir="${run_dir}/out"
    local input="${run_dir}/scf.in"
    local output rc version_line version version_re

    if ! command -v "${PW_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${PW_BIN}" >&2
        return 1
    fi

    mkdir -p "${outdir}"
    write_scf_input "${input}" "si_ver" "${outdir}" "1 1 1 0 0 0" "1.0d-4"

    if output="$("${PW_BIN}" -in "${input}" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if (( rc != 0 )); then
        printf 'FAIL: pw.x version run exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if ! version_line="$(grep -m1 'Program PWSCF v\.' <<< "${output}")"; then
        printf 'FAIL: pw.x did not print a version banner: %s\n' \
            "${output}" >&2
        return 1
    fi

    version_re='Program PWSCF v\.([^[:space:]]+) starts on'
    if [[ "${version_line}" =~ ${version_re} ]]; then
        version="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected pw.x version banner: %s\n' \
            "${version_line}" >&2
        return 1
    fi

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> banner=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" "${version_line}" >&2
        return 1
    fi

    printf 'PASS: exact pw.x version from banner: %s\n' "${version}"
}

test_core_function() {
    local run_dir="${WORK_DIR}/core"
    local outdir="${run_dir}/out"
    local input="${run_dir}/scf.in"
    local save_dir="${outdir}/si_core.save"
    local output rc energy_line energy energy_re

    if [[ -z "${ESPRESSO_PSEUDO:-}" || ! -r "${ESPRESSO_PSEUDO}/${PSEUDO_FILE}" ]]; then
        printf 'FAIL: pseudopotential not readable via ESPRESSO_PSEUDO: %s\n' \
            "${ESPRESSO_PSEUDO:-<unset>}/${PSEUDO_FILE}" >&2
        return 1
    fi

    mkdir -p "${outdir}"
    write_scf_input "${input}" "si_core" "${outdir}" "2 2 2 0 0 0" "1.0d-6"

    if output="$("${PW_BIN}" -in "${input}" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if (( rc != 0 )); then
        printf 'FAIL: pw.x SCF exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -q 'convergence has been achieved' <<< "${output}"; then
        printf 'FAIL: SCF did not report convergence: %s\n' \
            "${output}" >&2
        return 1
    fi

    if ! grep -q 'JOB DONE\.' <<< "${output}"; then
        printf 'FAIL: pw.x did not report JOB DONE: %s\n' \
            "${output}" >&2
        return 1
    fi

    if ! energy_line="$(grep -m1 '^[[:space:]]*!.*total energy' <<< "${output}")"; then
        printf 'FAIL: SCF output has no total energy line: %s\n' \
            "${output}" >&2
        return 1
    fi

    energy_re='^[[:space:]]*!.*total energy[[:space:]]*=[[:space:]]*(-[0-9]+\.[0-9]+)[[:space:]]+Ry'
    if [[ "${energy_line}" =~ ${energy_re} ]]; then
        energy="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected total energy line: %s\n' \
            "${energy_line}" >&2
        return 1
    fi

    if [[ ! -s "${save_dir}/data-file-schema.xml" ]]; then
        printf 'FAIL: SCF result file missing: %s\n' \
            "${save_dir}/data-file-schema.xml" >&2
        return 1
    fi

    printf 'PASS: Si SCF converged with total energy %s Ry and wrote %s\n' \
        "${energy}" "${save_dir}/data-file-schema.xml"
}

test_mpi_launch() {
    local run_dir="${WORK_DIR}/mpi"
    local outdir="${run_dir}/out"
    local input="${run_dir}/scf.in"
    local output rc

    if ! command -v mpirun >/dev/null 2>&1; then
        printf 'FAIL: mpirun not found in PATH\n' >&2
        return 1
    fi

    mkdir -p "${outdir}"
    write_scf_input "${input}" "si_mpi" "${outdir}" "1 1 1 0 0 0" "1.0d-4"

    if output="$(mpirun --oversubscribe -np 2 "${PW_BIN}" -in "${input}" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if (( rc != 0 )); then
        printf 'FAIL: mpirun pw.x SCF exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -q 'convergence has been achieved' <<< "${output}"; then
        printf 'FAIL: MPI SCF did not report convergence: %s\n' \
            "${output}" >&2
        return 1
    fi

    if ! grep -q 'JOB DONE\.' <<< "${output}"; then
        printf 'FAIL: MPI pw.x did not report JOB DONE: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: MPI pw.x SCF converged under mpirun -np 2\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: cannot create temporary directory\n' >&2
        return 1
    }

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi
    if ! test_mpi_launch; then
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
