#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="plumed"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" info --long-version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_driver_distance() {
    local output rc line header_found=0 data_found=0
    local -a parts=()

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }

    cat > "${WORK_DIR}/plumed.dat" <<'EOF'
d: DISTANCE ATOMS=1,2
PRINT ARG=d FILE=colvar
EOF

    cat > "${WORK_DIR}/trajectory.xyz" <<'EOF'
2
10.0 10.0 10.0
A 0.0 0.0 0.0
B 1.0 0.0 0.0
EOF

    if output="$(cd "${WORK_DIR}" && "${BINARY}" driver --plumed plumed.dat --ixyz trajectory.xyz --length-units A 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: plumed driver exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/colvar" ]]; then
        printf 'FAIL: driver did not produce colvar output: %s\n' "${output}" >&2
        return 1
    fi

    while IFS= read -r line || [[ -n "${line}" ]]; do
        if [[ "${line}" == "#! FIELDS time d" ]]; then
            header_found=1
        elif [[ "${line}" != \#* ]]; then
            read -r -a parts <<< "${line}"
            if (( ${#parts[@]} >= 2 )) && \
               [[ "${parts[0]}" == "0.000000" ]] && \
               [[ "${parts[1]}" == "0.100000" ]]; then
                data_found=1
            fi
        fi
    done < "${WORK_DIR}/colvar"

    if (( header_found == 0 )); then
        printf 'FAIL: colvar missing expected header "#! FIELDS time d"\n' >&2
        while IFS= read -r line || [[ -n "${line}" ]]; do
            printf 'colvar: %s\n' "${line}" >&2
        done < "${WORK_DIR}/colvar"
        return 1
    fi

    if (( data_found == 0 )); then
        printf 'FAIL: colvar missing expected distance value 0.100000 nm\n' >&2
        while IFS= read -r line || [[ -n "${line}" ]]; do
            printf 'colvar: %s\n' "${line}" >&2
        done < "${WORK_DIR}/colvar"
        return 1
    fi

    printf 'PASS: driver computed DISTANCE=0.1 nm from xyz trajectory\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_driver_distance; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
