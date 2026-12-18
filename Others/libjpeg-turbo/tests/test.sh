#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc version

    if ! command -v cjpeg >/dev/null 2>&1; then
        printf 'FAIL: cjpeg not found in PATH\n' >&2
        return 1
    fi

    if output="$(cjpeg -version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cjpeg -version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! "${output}" =~ ^libjpeg-turbo\ version\ ([^[:space:]]+)\ \(build\ .+\)$ ]]; then
        printf 'FAIL: unexpected cjpeg -version output: <%s>\n' "${output}" >&2
        return 1
    fi
    version="${BASH_REMATCH[1]}"

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" >&2
        return 1
    fi

    printf 'PASS: exact cjpeg version: %s\n' "${version}"
}

check_pixel() {
    local file="$1" width="$2" x="$3" y="$4"
    local er="$5" eg="$6" eb="$7" tol="$8"
    local offset rgb r g b dr dg db

    offset=$(( 13 + (y * width + x) * 3 ))
    if ! rgb="$(od -An -tu1 -j "${offset}" -N 3 "${file}" 2>&1)"; then
        printf 'FAIL: od failed reading pixel (%s,%s) from %s: %s\n' \
            "${x}" "${y}" "${file}" "${rgb}" >&2
        return 1
    fi
    read -r r g b <<< "${rgb}"
    if [[ -z "${r:-}" || -z "${g:-}" || -z "${b:-}" ]]; then
        printf 'FAIL: could not read pixel (%s,%s) from %s\n' \
            "${x}" "${y}" "${file}" >&2
        return 1
    fi

    dr=$(( r - er ))
    if (( dr < 0 )); then dr=$(( -dr )); fi
    dg=$(( g - eg ))
    if (( dg < 0 )); then dg=$(( -dg )); fi
    db=$(( b - eb ))
    if (( db < 0 )); then db=$(( -db )); fi

    if (( dr > tol || dg > tol || db > tol )); then
        printf 'FAIL: pixel (%s,%s) in %s expected~(%s,%s,%s) tol %s actual=(%s,%s,%s)\n' \
            "${x}" "${y}" "${file}" "${er}" "${eg}" "${eb}" "${tol}" \
            "${r}" "${g}" "${b}" >&2
        return 1
    fi
    return 0
}

check_pixel_match() {
    local file1="$1" width1="$2" x1="$3" y1="$4"
    local file2="$5" width2="$6" x2="$7" y2="$8" tol="$9"
    local off1 off2 rgb1 rgb2 r1 g1 b1 r2 g2 b2 dr dg db

    off1=$(( 13 + (y1 * width1 + x1) * 3 ))
    off2=$(( 13 + (y2 * width2 + x2) * 3 ))
    if ! rgb1="$(od -An -tu1 -j "${off1}" -N 3 "${file1}" 2>&1)"; then
        printf 'FAIL: od failed reading (%s,%s) from %s: %s\n' \
            "${x1}" "${y1}" "${file1}" "${rgb1}" >&2
        return 1
    fi
    if ! rgb2="$(od -An -tu1 -j "${off2}" -N 3 "${file2}" 2>&1)"; then
        printf 'FAIL: od failed reading (%s,%s) from %s: %s\n' \
            "${x2}" "${y2}" "${file2}" "${rgb2}" >&2
        return 1
    fi
    read -r r1 g1 b1 <<< "${rgb1}"
    read -r r2 g2 b2 <<< "${rgb2}"
    if [[ -z "${r1:-}" || -z "${g1:-}" || -z "${b1:-}" || \
          -z "${r2:-}" || -z "${g2:-}" || -z "${b2:-}" ]]; then
        printf 'FAIL: could not read pixels for lossless comparison\n' >&2
        return 1
    fi

    dr=$(( r1 - r2 ))
    if (( dr < 0 )); then dr=$(( -dr )); fi
    dg=$(( g1 - g2 ))
    if (( dg < 0 )); then dg=$(( -dg )); fi
    db=$(( b1 - b2 ))
    if (( db < 0 )); then db=$(( -db )); fi

    if (( dr > tol || dg > tol || db > tol )); then
        printf 'FAIL: rotation changed pixel: %s(%s,%s)=(%s,%s,%s) vs %s(%s,%s)=(%s,%s,%s) tol %s\n' \
            "${file1}" "${x1}" "${y1}" "${r1}" "${g1}" "${b1}" \
            "${file2}" "${x2}" "${y2}" "${r2}" "${g2}" "${b2}" "${tol}" >&2
        return 1
    fi
    return 0
}

test_encode_decode_rotate() {
    local output rc magic header size row col

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: mktemp -d failed\n' >&2
        return 1
    }

    {
        printf 'P6\n32 16\n255\n'
        for ((row = 0; row < 8; row++)); do
            for ((col = 0; col < 16; col++)); do
                printf '\377\000\000'
            done
            for ((col = 0; col < 16; col++)); do
                printf '\000\377\000'
            done
        done
        for ((row = 0; row < 8; row++)); do
            for ((col = 0; col < 16; col++)); do
                printf '\000\000\377'
            done
            for ((col = 0; col < 16; col++)); do
                printf '\377\377\377'
            done
        done
    } > "${WORK_DIR}/input.ppm"

    if output="$(cjpeg -quality 90 -outfile "${WORK_DIR}/out.jpg" "${WORK_DIR}/input.ppm" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cjpeg encode exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    magic="$(od -An -tx1 -N 2 "${WORK_DIR}/out.jpg" | tr -d ' \n')"
    if [[ "${magic}" != "ffd8" ]]; then
        printf 'FAIL: cjpeg output is not a JPEG (magic=<%s>)\n' "${magic}" >&2
        return 1
    fi
    size="$(wc -c < "${WORK_DIR}/out.jpg")"
    size="${size//[[:space:]]/}"
    if (( size <= 100 )); then
        printf 'FAIL: cjpeg output too small: %s bytes\n' "${size}" >&2
        return 1
    fi

    if output="$(djpeg -outfile "${WORK_DIR}/decoded.ppm" "${WORK_DIR}/out.jpg" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: djpeg decode exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    header="$(head -n 3 "${WORK_DIR}/decoded.ppm")"
    if [[ "${header}" != $'P6\n32 16\n255' ]]; then
        printf 'FAIL: decoded PPM header mismatch: <%s>\n' "${header}" >&2
        return 1
    fi
    size="$(wc -c < "${WORK_DIR}/decoded.ppm")"
    size="${size//[[:space:]]/}"
    if [[ "${size}" != "1549" ]]; then
        printf 'FAIL: decoded PPM size mismatch: expected=<1549> actual=<%s>\n' "${size}" >&2
        return 1
    fi

    check_pixel "${WORK_DIR}/decoded.ppm" 32 4 4 255 0 0 45 || return 1
    check_pixel "${WORK_DIR}/decoded.ppm" 32 28 4 0 255 0 45 || return 1
    check_pixel "${WORK_DIR}/decoded.ppm" 32 4 12 0 0 255 45 || return 1
    check_pixel "${WORK_DIR}/decoded.ppm" 32 28 12 255 255 255 45 || return 1

    if output="$(jpegtran -rotate 90 -outfile "${WORK_DIR}/rotated.jpg" "${WORK_DIR}/out.jpg" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: jpegtran rotate exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$(djpeg -outfile "${WORK_DIR}/rotated.ppm" "${WORK_DIR}/rotated.jpg" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: djpeg decode of rotated JPEG exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    header="$(head -n 3 "${WORK_DIR}/rotated.ppm")"
    if [[ "${header}" != $'P6\n16 32\n255' ]]; then
        printf 'FAIL: rotated PPM header mismatch: <%s>\n' "${header}" >&2
        return 1
    fi
    size="$(wc -c < "${WORK_DIR}/rotated.ppm")"
    size="${size//[[:space:]]/}"
    if [[ "${size}" != "1549" ]]; then
        printf 'FAIL: rotated PPM size mismatch: expected=<1549> actual=<%s>\n' "${size}" >&2
        return 1
    fi

    check_pixel "${WORK_DIR}/rotated.ppm" 16 12 8 255 0 0 45 || return 1
    check_pixel "${WORK_DIR}/rotated.ppm" 16 12 24 0 255 0 45 || return 1
    check_pixel "${WORK_DIR}/rotated.ppm" 16 4 8 0 0 255 45 || return 1
    check_pixel "${WORK_DIR}/rotated.ppm" 16 4 24 255 255 255 45 || return 1

    check_pixel_match "${WORK_DIR}/decoded.ppm" 32 4 4 \
        "${WORK_DIR}/rotated.ppm" 16 12 8 5 || return 1
    check_pixel_match "${WORK_DIR}/decoded.ppm" 32 28 4 \
        "${WORK_DIR}/rotated.ppm" 16 12 24 5 || return 1
    check_pixel_match "${WORK_DIR}/decoded.ppm" 32 4 12 \
        "${WORK_DIR}/rotated.ppm" 16 4 8 5 || return 1
    check_pixel_match "${WORK_DIR}/decoded.ppm" 32 28 12 \
        "${WORK_DIR}/rotated.ppm" 16 4 24 5 || return 1

    printf 'PASS: PPM -> JPEG encode, JPEG -> PPM decode, pixel content, and 90-degree lossless rotation\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_encode_decode_rotate; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
