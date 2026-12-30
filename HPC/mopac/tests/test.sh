#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="mopac"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

write_water_input() {
    local input="$1"

    cat > "${input}" <<'MOP_EOF'
1SCF
3
Self-consistent field calculation (1SCF keyword) of a water molecule with PM7 (the default semiempirical model)
H -0.02110 -0.00200  0.00000
O  0.83450  0.45190  0.00000
H  1.47690 -0.27300  0.00000
MOP_EOF
}

test_version() {
    local output rc version_line actual

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: "%s --version" exited %s: %s\n' \
            "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    version_line="${output%%$'\n'*}"
    if [[ "${version_line}" =~ ^MOPAC[[:space:]]+version[[:space:]]+([^[:space:]]+)([[:space:]]+commit[[:space:]]+[0-9a-fA-F]+)?$ ]]; then
        actual="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected version output: <%s>\n' "${output}" >&2
        return 1
    fi

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> raw=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" "${version_line}" >&2
        return 1
    fi

    printf 'PASS: exact MOPAC version reported by --version: %s\n' "${actual}"
}

test_water_pm7_scf() {
    local rc run_log out_file arc_file hof_line hof_value

    WORK_DIR="$(mktemp -d)"
    write_water_input "${WORK_DIR}/water.mop"
    run_log="${WORK_DIR}/run.log"
    out_file="${WORK_DIR}/water.out"
    arc_file="${WORK_DIR}/water.arc"

    if ( cd "${WORK_DIR}" && "${BINARY}" water.mop >"${run_log}" 2>&1 ); then
        :
    else
        rc=$?
        printf 'FAIL: "%s water.mop" exited %s; output:\n' "${BINARY}" "${rc}" >&2
        cat "${run_log}" >&2
        return 1
    fi

    if [[ ! -s "${out_file}" ]]; then
        printf 'FAIL: MOPAC did not create non-empty output file %s; stdout/stderr:\n' \
            "${out_file}" >&2
        cat "${run_log}" >&2
        return 1
    fi

    if ! grep -Fq "SCF FIELD WAS ACHIEVED" "${out_file}"; then
        printf 'FAIL: SCF did not converge in %s; tail of output:\n' "${out_file}" >&2
        tail -n 40 "${out_file}" >&2
        return 1
    fi

    if ! grep -Fq "* JOB ENDED NORMALLY *" "${out_file}"; then
        printf 'FAIL: normal termination marker missing from %s; tail of output:\n' \
            "${out_file}" >&2
        tail -n 40 "${out_file}" >&2
        return 1
    fi

    hof_line="$(grep -m1 "FINAL HEAT OF FORMATION" "${out_file}")"
    if [[ -z "${hof_line}" ]]; then
        printf 'FAIL: FINAL HEAT OF FORMATION missing from %s\n' "${out_file}" >&2
        return 1
    fi

    if [[ "${hof_line}" =~ FINAL[[:space:]]+HEAT[[:space:]]+OF[[:space:]]+FORMATION[[:space:]]*=[[:space:]]*(-?[0-9]+(\.[0-9]+)?)[[:space:]]+KCAL/MOL ]]; then
        hof_value="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: could not parse heat of formation from line: <%s>\n' \
            "${hof_line}" >&2
        return 1
    fi

    if ! awk -v value="${hof_value}" 'BEGIN { exit !(value >= -57.75 && value <= -57.63) }'; then
        printf 'FAIL: water PM7 heat of formation out of expected range [-57.75, -57.63] KCAL/MOL; actual=<%s> line=<%s>\n' \
            "${hof_value}" "${hof_line}" >&2
        return 1
    fi

    if [[ ! -s "${arc_file}" ]]; then
        printf 'FAIL: MOPAC did not create non-empty archive file %s\n' "${arc_file}" >&2
        return 1
    fi

    if ! grep -Fq "HEAT OF FORMATION" "${arc_file}"; then
        printf 'FAIL: archive file %s does not contain HEAT OF FORMATION\n' "${arc_file}" >&2
        return 1
    fi

    printf 'PASS: water PM7 1SCF converged and reported heat of formation %s KCAL/MOL with .out and .arc artifacts\n' \
        "${hof_value}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_water_pm7_scf; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
