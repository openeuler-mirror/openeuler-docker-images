#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

MRCONVERT="mrconvert"
MRINFO="mrinfo"
MRSTATS="mrstats"
MRCALC="mrcalc"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output first_line rc

    if ! command -v "${MRCONVERT}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${MRCONVERT}" >&2
        return 1
    fi

    if output="$("${MRCONVERT}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: mrconvert --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" != "== mrconvert ${EXPECTED_VERSION} ==" ]]; then
        printf 'FAIL: version mismatch: expected=<== mrconvert %s ==> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${first_line}"
}

create_input_image() {
    local mih="$1"
    local dat="$2"

    python3 - "${mih}" "${dat}" <<'PY'
import os
import struct
import sys

mih, dat = sys.argv[1], sys.argv[2]
header = (
    "mrtrix image\n"
    "dim: 2,2,2\n"
    "vox: 1,1,1\n"
    "layout: +0,+1,+2\n"
    "datatype: Float32LE\n"
    "transform: 1,0,0,0\n"
    "transform: 0,1,0,0\n"
    "transform: 0,0,1,0\n"
    "file: " + os.path.basename(dat) + "\n"
    "END\n"
)
with open(mih, "w", encoding="ascii") as f:
    f.write(header)
with open(dat, "wb") as f:
    f.write(struct.pack("<8f", 0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0))
PY
}

test_core_data_path() {
    local input_mih input_dat converted doubled
    local output rc size_line mean_line

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    }
    input_mih="${WORK_DIR}/input.mih"
    input_dat="${WORK_DIR}/input.dat"
    converted="${WORK_DIR}/converted.mif"
    doubled="${WORK_DIR}/doubled.mif"

    if ! create_input_image "${input_mih}" "${input_dat}"; then
        printf 'FAIL: unable to create synthetic MRtrix test image\n' >&2
        return 1
    fi

    if output="$("${MRCONVERT}" "${input_mih}" "${converted}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: mrconvert input conversion exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${MRINFO}" "${converted}" -size 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: mrinfo -size exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    size_line="${output%%$'\n'*}"
    size_line="${size_line%"${size_line##*[![:space:]]}"}"
    if [[ "${size_line}" != "2 2 2" ]]; then
        printf 'FAIL: converted image size mismatch: expected=<2 2 2> actual=<%s>\n' \
            "${size_line}" >&2
        return 1
    fi

    if output="$("${MRSTATS}" "${converted}" -output mean 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: mrstats -output mean exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    mean_line="${output%%$'\n'*}"
    mean_line="${mean_line%"${mean_line##*[![:space:]]}"}"
    if [[ "${mean_line}" != "3.5" ]]; then
        printf 'FAIL: converted image mean mismatch: expected=<3.5> actual=<%s>\n' \
            "${mean_line}" >&2
        return 1
    fi

    if output="$("${MRCALC}" "${converted}" 2 -mult "${doubled}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: mrcalc -mult exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${MRSTATS}" "${doubled}" -output mean 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: mrstats on mrcalc output exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    mean_line="${output%%$'\n'*}"
    mean_line="${mean_line%"${mean_line##*[![:space:]]}"}"
    if [[ "${mean_line}" != "7" ]]; then
        printf 'FAIL: doubled image mean mismatch: expected=<7> actual=<%s>\n' \
            "${mean_line}" >&2
        return 1
    fi

    printf 'PASS: mrconvert/mrinfo/mrstats/mrcalc data path preserved values (mean 3.5 -> doubled 7)\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_data_path; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
