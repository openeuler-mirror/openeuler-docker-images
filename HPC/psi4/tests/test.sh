#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""
PSI_PID=""

cleanup() {
    if [[ -n "${PSI_PID}" ]]; then
        kill "${PSI_PID}" 2>/dev/null
        wait "${PSI_PID}" 2>/dev/null
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v psi4 >/dev/null 2>&1; then
        printf 'FAIL: psi4 binary not found on PATH\n' >&2
        return 1
    fi

    if output="$(psi4 --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: psi4 --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact Psi4 version %s\n' "${output}"
}

test_scf_energy() {
    local output rc waited pid

    cat > "${WORK_DIR}/input.dat" <<'INPUT'
molecule h2 {
  0 1
  H 0.0 0.0 0.0
  H 0.0 0.0 0.74
}

set {
  basis sto-3g
  scf_type pk
  e_convergence 1.e-6
}

energy('scf')
INPUT

    (
        cd "${WORK_DIR}" || exit 1
        export HOME="${WORK_DIR}"
        export PSI_SCRATCH="${WORK_DIR}/scratch"
        exec psi4 -i input.dat -o output.dat
    ) >/dev/null 2>&1 &
    pid=$!
    PSI_PID="${pid}"
    waited=0
    while kill -0 "${pid}" 2>/dev/null; do
        if (( waited >= 180 )); then
            kill "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null
            PSI_PID=""
            printf 'FAIL: psi4 SCF calculation timed out after %ss\n' \
                "${waited}" >&2
            return 1
        fi
        sleep 1
        waited=$((waited + 1))
    done

    rc=0
    if wait "${pid}"; then
        :
    else
        rc=$?
    fi
    PSI_PID=""

    if (( rc != 0 )); then
        printf 'FAIL: psi4 input run exited %s\n' "${rc}" >&2
        if [[ -f "${WORK_DIR}/output.dat" ]]; then
            tail -n 20 "${WORK_DIR}/output.dat" >&2
        fi
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/output.dat" ]]; then
        printf 'FAIL: psi4 did not produce output file %s\n' \
            "${WORK_DIR}/output.dat" >&2
        return 1
    fi

    output="$(cat "${WORK_DIR}/output.dat")"

    if [[ "${output}" != *"@RHF Final Energy:"* ]]; then
        printf 'FAIL: missing RHF Final Energy line in Psi4 output\n' >&2
        return 1
    fi

    if [[ "${output}" != *"Psi4 exiting successfully"* ]]; then
        printf 'FAIL: missing success marker in Psi4 output\n' >&2
        return 1
    fi

    printf 'PASS: SCF calculation produced @RHF Final Energy and clean exit marker\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/psi4-test.XXXXXX")"; then
        printf 'FAIL: cannot create temporary work directory\n' >&2
        return 1
    fi
    if ! mkdir -p "${WORK_DIR}/scratch"; then
        printf 'FAIL: cannot create scratch directory\n' >&2
        return 1
    fi

    test_version || failures=$((failures + 1))
    test_scf_energy || failures=$((failures + 1))

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
