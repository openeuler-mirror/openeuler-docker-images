#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON_BIN="python3"
CLI_BIN="py4vasp"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out rc

    if ! command -v "${PYTHON_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: %s not found in PATH\n' "${PYTHON_BIN}" >&2
        return 1
    fi

    if out="$("${PYTHON_BIN}" -c 'import py4vasp; print(py4vasp.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: reading py4vasp.__version__ exited %s: %s\n' \
            "${rc}" "${out}" >&2
        return 1
    fi

    if [[ "${out}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${out}" >&2
        return 1
    fi

    printf 'PASS: exact py4vasp version: %s\n' "${out}"
}

test_hdf5_to_lammps() {
    local demo_dir demo_out demo_rc
    local cli_out cli_err cli_rc out marker

    if ! command -v "${CLI_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: %s not found in PATH\n' "${CLI_BIN}" >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)"
    demo_dir="${WORK_DIR}/demo"

    if demo_out="$("${PYTHON_BIN}" -c \
        'import sys; from py4vasp import demo; demo.calculation(sys.argv[1])' \
        "${demo_dir}" 2>&1)"; then
        :
    else
        demo_rc=$?
        printf 'FAIL: generating example VASP HDF5 data exited %s: %s\n' \
            "${demo_rc}" "${demo_out}" >&2
        return 1
    fi

    if [[ ! -f "${demo_dir}/vaspout.h5" ]]; then
        printf 'FAIL: demo.calculation did not create %s/vaspout.h5\n' \
            "${demo_dir}" >&2
        return 1
    fi

    if "${CLI_BIN}" convert structure lammps --from "${demo_dir}" \
        >"${WORK_DIR}/convert.out" 2>"${WORK_DIR}/convert.err"; then
        :
    else
        cli_rc=$?
        printf 'FAIL: py4vasp convert structure lammps exited %s: %s\n' \
            "${cli_rc}" "$(<"${WORK_DIR}/convert.err")" >&2
        return 1
    fi

    out="$(<"${WORK_DIR}/convert.out")"
    for marker in "Configuration 1: system" "7 atoms" "3 atom types" "Atoms # atomic"; do
        if [[ "${out}" != *"${marker}"* ]]; then
            printf 'FAIL: LAMMPS output missing marker <%s>\n' "${marker}" >&2
            printf 'actual output: %s\n' "${out}" >&2
            return 1
        fi
    done

    printf 'PASS: HDF5 calculation read and converted to LAMMPS structure\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_hdf5_to_lammps; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
