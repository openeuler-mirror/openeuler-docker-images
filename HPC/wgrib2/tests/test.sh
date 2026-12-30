#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="wgrib2"
WORK_DIR=""
INVENTORY='1:0:d=2009060500:TMP:500 mb:180 hour fcst:ENS=+19'
EXPECTED_TEXT=$'2 2\n12.5\n17.5\n2.5\n7.5'
SIMPLE_GRIB2_HEX='\x47\x52\x49\x42\x00\x00\x00\x02\x00\x00\x00\x00\x00\x00\x00\xba\x00\x00\x00\x15\x01\x00\x07\x00\x02\x02\x01\x01\x07\xd9\x06\x05\x00\x00\x00\x00\x04\x00\x00\x00\x48\x03\x00\x00\x00\x00\x04\x00\x00\x00\x00\x06\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x00\x00\x02\x00\x00\x00\x00\x00\x00\x00\x00\x00\x98\x96\x80\x00\x00\x00\x00\x30\x00\x00\x00\x00\x00\x98\x96\x80\x00\x98\x96\x80\x00\x98\x96\x80\x00\x00\x00\x00\x25\x04\x00\x00\x00\x01\x00\x00\x04\x00\x50\x00\x00\x00\x01\x00\x00\x00\xb4\x64\x00\x00\x00\xc3\x50\xff\x00\x00\x00\x00\x00\x03\x13\x0a\x00\x00\x00\x15\x05\x00\x00\x00\x04\x00\x00\x00\x00\x00\x00\x00\x00\x00\x01\x08\x00\x00\x00\x00\x06\x06\xff\x00\x00\x00\x09\x07\x19\x4b\x7d\xaf\x37\x37\x37\x37'
PNG_GRIB2_HEX='\x47\x52\x49\x42\x00\x00\x00\x02\x00\x00\x00\x00\x00\x00\x00\xfc\x00\x00\x00\x15\x01\x00\x07\x00\x02\x02\x01\x01\x07\xd9\x06\x05\x00\x00\x00\x00\x04\x00\x00\x00\x48\x03\x00\x00\x00\x00\x04\x00\x00\x00\x00\x06\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x00\x00\x02\x00\x00\x00\x00\x00\x00\x00\x00\x00\x98\x96\x80\x00\x00\x00\x00\x30\x00\x00\x00\x00\x00\x98\x96\x80\x00\x98\x96\x80\x00\x98\x96\x80\x00\x00\x00\x00\x25\x04\x00\x00\x00\x01\x00\x00\x04\x00\x50\x00\x00\x00\x01\x00\x00\x00\xb4\x64\x00\x00\x00\xc3\x50\xff\x00\x00\x00\x00\x00\x03\x13\x0a\x00\x00\x00\x15\x05\x00\x00\x00\x04\x00\x29\x00\x00\x00\x00\x00\x00\x00\x01\x08\x00\x00\x00\x00\x06\x06\xff\x00\x00\x00\x4b\x07\x89\x50\x4e\x47\x0d\x0a\x1a\x0a\x00\x00\x00\x0d\x49\x48\x44\x52\x00\x00\x00\x04\x00\x00\x00\x01\x08\x00\x00\x00\x00\xdc\x57\x50\x11\x00\x00\x00\x0d\x49\x44\x41\x54\x78\xda\x63\x90\xf4\xae\x5d\x0f\x00\x02\xf3\x01\x91\x58\x07\x8e\x55\x00\x00\x00\x00\x49\x45\x4e\x44\xae\x42\x60\x82\x37\x37\x37\x37'

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

create_simple_grib() {
    local target="$1"
    printf '%b' "${SIMPLE_GRIB2_HEX}" > "${target}"
}

create_png_grib() {
    local target="$1"
    printf '%b' "${PNG_GRIB2_HEX}" > "${target}"
}

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    output="$("${BINARY}" -version 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 8 ]]; then
        printf 'FAIL: %s -version exited %s (expected 8): %s\n' \
            "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_inventory() {
    local grib="${WORK_DIR}/simple.grib2"
    local output rc

    output="$("${BINARY}" "${grib}" 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: inventory command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${INVENTORY}" ]]; then
        printf 'FAIL: inventory mismatch: expected=<%s> actual=<%s>\n' \
            "${INVENTORY}" "${output}" >&2
        return 1
    fi

    printf 'PASS: grib2 inventory metadata: %s\n' "${output}"
}

test_decode_text_values() {
    local grib="${WORK_DIR}/simple.grib2"
    local values_file="${WORK_DIR}/simple_values.txt"
    local output rc actual_text

    output="$("${BINARY}" "${grib}" -text "${values_file}" 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: -text command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -f "${values_file}" ]]; then
        printf 'FAIL: -text output file not created: %s\n' "${values_file}" >&2
        return 1
    fi

    actual_text="$(<"${values_file}")"
    if [[ "${actual_text}" != "${EXPECTED_TEXT}" ]]; then
        printf 'FAIL: decoded packed grid mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_TEXT}" "${actual_text}" >&2
        return 1
    fi

    printf 'PASS: decoded simple-packed 2x2 grid with distinct scaled values\n'
}

test_grib_out_roundtrip() {
    local grib="${WORK_DIR}/simple.grib2"
    local out_grib="${WORK_DIR}/roundtrip.grib2"
    local out_values="${WORK_DIR}/roundtrip_values.txt"
    local output rc

    output="$("${BINARY}" "${grib}" -grib_out "${out_grib}" 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: -grib_out command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${out_grib}" ]]; then
        printf 'FAIL: -grib_out did not write a non-empty file: %s\n' "${out_grib}" >&2
        return 1
    fi

    output="$("${BINARY}" "${out_grib}" 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: reading roundtrip grib exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "${INVENTORY}" ]]; then
        printf 'FAIL: roundtrip inventory mismatch: expected=<%s> actual=<%s>\n' \
            "${INVENTORY}" "${output}" >&2
        return 1
    fi

    output="$("${BINARY}" "${out_grib}" -text "${out_values}" 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: decoding roundtrip grib exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ ! -f "${out_values}" ]]; then
        printf 'FAIL: roundtrip text output file not created: %s\n' "${out_values}" >&2
        return 1
    fi
    output="$(<"${out_values}")"
    if [[ "${output}" != "${EXPECTED_TEXT}" ]]; then
        printf 'FAIL: roundtrip data mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_TEXT}" "${output}" >&2
        return 1
    fi

    printf 'PASS: -grib_out write/re-read roundtrip preserved metadata and values\n'
}

test_png_compressed_decode() {
    local grib="${WORK_DIR}/png.grib2"
    local values_file="${WORK_DIR}/png_values.txt"
    local output rc actual_text

    output="$("${BINARY}" "${grib}" 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: reading PNG-compressed grib exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "${INVENTORY}" ]]; then
        printf 'FAIL: PNG-compressed inventory mismatch: expected=<%s> actual=<%s>\n' \
            "${INVENTORY}" "${output}" >&2
        return 1
    fi

    output="$("${BINARY}" "${grib}" -text "${values_file}" 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: PNG-compressed -text exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ ! -f "${values_file}" ]]; then
        printf 'FAIL: PNG-compressed text output not created: %s\n' "${values_file}" >&2
        return 1
    fi
    actual_text="$(<"${values_file}")"
    if [[ "${actual_text}" != "${EXPECTED_TEXT}" ]]; then
        printf 'FAIL: PNG-compressed decode mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_TEXT}" "${actual_text}" >&2
        return 1
    fi

    printf 'PASS: PNG-compressed GRIB2 decoded to the expected distinct values\n'
}

test_netcdf_output() {
    local grib="${WORK_DIR}/simple.grib2"
    local nc_file="${WORK_DIR}/output.nc"
    local output rc magic

    output="$("${BINARY}" "${grib}" -nc3 -netcdf "${nc_file}" 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: -netcdf command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${nc_file}" ]]; then
        printf 'FAIL: -netcdf did not write a non-empty file: %s\n' "${nc_file}" >&2
        return 1
    fi

    magic="$(head -c 3 "${nc_file}")"
    if [[ "${magic}" != "CDF" ]]; then
        printf 'FAIL: netcdf output does not have classic CDF magic: <%s>\n' \
            "${magic}" >&2
        return 1
    fi

    printf 'PASS: -nc3 -netcdf wrote a classic NetCDF file\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary work directory\n' >&2
        return 1
    fi

    if ! create_simple_grib "${WORK_DIR}/simple.grib2"; then
        printf 'FAIL: unable to create simple-packed GRIB2 fixture\n' >&2
        return 1
    fi
    if ! create_png_grib "${WORK_DIR}/png.grib2"; then
        printf 'FAIL: unable to create PNG-compressed GRIB2 fixture\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_inventory; then
        failures=$((failures + 1))
    fi
    if ! test_decode_text_values; then
        failures=$((failures + 1))
    fi
    if ! test_grib_out_roundtrip; then
        failures=$((failures + 1))
    fi
    if ! test_png_compressed_decode; then
        failures=$((failures + 1))
    fi
    if ! test_netcdf_output; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
