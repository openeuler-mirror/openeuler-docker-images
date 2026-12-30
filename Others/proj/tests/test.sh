#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
        WORK_DIR=""
    fi
}
trap cleanup EXIT

find_bin() {
    local name="$1" p
    if command -v "${name}" >/dev/null 2>&1; then
        command -v "${name}"
        return 0
    fi
    for p in /usr/local/bin/"${name}" /usr/bin/"${name}" /bin/"${name}"; do
        if [[ -x "${p}" ]]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_cct_version() {
    local bin output rc actual

    if ! bin="$(find_bin cct)"; then
        printf 'FAIL: cct binary not found\n' >&2
        return 1
    fi

    if output="$("${bin}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cct --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" =~ ^cct:\ Rel\.\ ([0-9]+\.[0-9]+\.[0-9]+), ]]; then
        actual="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected cct version output: <%s>\n' "${output}" >&2
        return 1
    fi

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> raw=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact cct version: %s\n' "${actual}"
}

test_cs2cs_epsg_transform() {
    local bin output rc errfile expected

    if ! bin="$(find_bin cs2cs)"; then
        printf 'FAIL: cs2cs binary not found\n' >&2
        return 1
    fi

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    fi
    errfile="${WORK_DIR}/cs2cs.err"

    if output="$(printf '%s\n' '64.44444444 2.9586342556' | \
            "${bin}" EPSG:4807 EPSG:27572 2>"${errfile}")"; then
        :
    else
        rc=$?
        printf 'FAIL: cs2cs EPSG transform exited %s: %s\n' \
            "${rc}" "$(cat "${errfile}")" >&2
        return 1
    fi

    expected="$(printf '760724.02\t3457334.86 0.00')"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: cs2cs EPSG transform mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: cs2cs transformed EPSG:4807 to EPSG:27572 correctly\n'
}

test_proj_projection_factors() {
    local bin output rc errfile expected

    if ! bin="$(find_bin proj)"; then
        printf 'FAIL: proj binary not found\n' >&2
        return 1
    fi

    if [[ -z "${WORK_DIR}" ]]; then
        if ! WORK_DIR="$(mktemp -d)"; then
            printf 'FAIL: unable to create temporary directory\n' >&2
            return 1
        fi
    fi
    errfile="${WORK_DIR}/proj.err"

    if output="$(printf '%s\n' '-63 0' | \
            "${bin}" EPSG:32620 -S 2>"${errfile}")"; then
        :
    else
        rc=$?
        printf 'FAIL: proj EPSG:32620 -S exited %s: %s\n' \
            "${rc}" "$(cat "${errfile}")" >&2
        return 1
    fi

    expected="$(printf '500000.00\t0.00\t<0.9996 0.9996 0.9992 0 0.9996 0.9996>')"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: proj projection mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: proj projected EPSG:32620 and reported scale factors\n'
}

test_cct_pipeline_transform() {
    local bin output rc errfile expected

    if ! bin="$(find_bin cct)"; then
        printf 'FAIL: cct binary not found\n' >&2
        return 1
    fi

    if [[ -z "${WORK_DIR}" ]]; then
        if ! WORK_DIR="$(mktemp -d)"; then
            printf 'FAIL: unable to create temporary directory\n' >&2
            return 1
        fi
    fi
    errfile="${WORK_DIR}/cct.err"

    if output="$(printf '%s\n' '0.5 2' | \
            "${bin}" -d 6 -z 0 -t 0 +proj=pipeline +step \
            +proj=unitconvert +xy_in=m +xy_out=km 2>"${errfile}")"; then
        :
    else
        rc=$?
        printf 'FAIL: cct pipeline exited %s: %s\n' \
            "${rc}" "$(cat "${errfile}")" >&2
        return 1
    fi

    expected='     0.000500       0.002000      0.000000        0.0000'
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: cct pipeline mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: cct converted metres to kilometres through a pipeline\n'
}

test_projinfo_database_lookup() {
    local bin output rc errfile

    if ! bin="$(find_bin projinfo)"; then
        printf 'FAIL: projinfo binary not found\n' >&2
        return 1
    fi

    if [[ -z "${WORK_DIR}" ]]; then
        if ! WORK_DIR="$(mktemp -d)"; then
            printf 'FAIL: unable to create temporary directory\n' >&2
            return 1
        fi
    fi
    errfile="${WORK_DIR}/projinfo.err"

    if output="$("${bin}" EPSG:4326 2>"${errfile}")"; then
        :
    else
        rc=$?
        printf 'FAIL: projinfo EPSG:4326 exited %s: %s\n' \
            "${rc}" "$(cat "${errfile}")" >&2
        return 1
    fi

    if ! grep -Fxq 'PROJ.4 string:' <<< "${output}" || \
       ! grep -Fxq '+proj=longlat +datum=WGS84 +no_defs +type=crs' <<< "${output}" || \
       ! grep -Fq 'ID["EPSG",4326]]' <<< "${output}"; then
        printf 'FAIL: projinfo EPSG:4326 output missing expected CRS definition:\n%s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: projinfo resolved EPSG:4326 from the PROJ database\n'
}

test_projinfo_invalid_crs() {
    local bin output rc errfile

    if ! bin="$(find_bin projinfo)"; then
        printf 'FAIL: projinfo binary not found\n' >&2
        return 1
    fi

    if [[ -z "${WORK_DIR}" ]]; then
        if ! WORK_DIR="$(mktemp -d)"; then
            printf 'FAIL: unable to create temporary directory\n' >&2
            return 1
        fi
    fi
    errfile="${WORK_DIR}/projinfo-invalid.err"

    if output="$("${bin}" EPSG:999999 2>"${errfile}")"; then
        printf 'FAIL: projinfo accepted nonexistent CRS EPSG:999999: %s\n' \
            "${output}" >&2
        return 1
    else
        rc=$?
    fi

    if (( rc == 0 )); then
        printf 'FAIL: projinfo returned zero for nonexistent CRS EPSG:999999\n' >&2
        return 1
    fi

    if [[ ! -s "${errfile}" ]]; then
        printf 'FAIL: projinfo rejected EPSG:999999 without an error diagnostic\n' >&2
        return 1
    fi

    printf 'PASS: projinfo rejected nonexistent CRS EPSG:999999 (exit %s)\n' "${rc}"
}

main() {
    local failures=0

    if ! test_cct_version; then
        failures=$((failures + 1))
    fi
    if ! test_cs2cs_epsg_transform; then
        failures=$((failures + 1))
    fi
    if ! test_proj_projection_factors; then
        failures=$((failures + 1))
    fi
    if ! test_cct_pipeline_transform; then
        failures=$((failures + 1))
    fi
    if ! test_projinfo_database_lookup; then
        failures=$((failures + 1))
    fi
    if ! test_projinfo_invalid_crs; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
