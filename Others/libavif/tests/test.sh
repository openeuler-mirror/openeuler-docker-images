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

write_sample_png() {
    local image_path="$1" rc

    base64 -d > "${image_path}" <<'PNG_B64'
iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAbElEQVR42g3JQQEAMAgDMZSgpEqq
hOepQAlKqmjLN1VFFypcTLHFFSmqmm7UuJlmm2vSP0QLCYsRK05EP0wbGZsxa87EP4YeNHiYYYcb
Mj+WXrR4mWWXW7I/jj50+JhjjztyP0IHBYcJGy4kPLAsVIH5pgt5AAAAAElFTkSuQmCC
PNG_B64
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: could not decode sample PNG (exit %s)\n' "${rc}" >&2
        return 1
    fi

    if [[ ! -s "${image_path}" ]]; then
        printf 'FAIL: sample PNG is missing or empty: %s\n' "${image_path}" >&2
        return 1
    fi
}

check_version_output() {
    local binary="$1" output rc first_line reported

    if ! command -v "${binary}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${binary}" >&2
        return 1
    fi

    if output="$("${binary}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --version exited %s: %s\n' \
            "${binary}" "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" != "Version: "* ]]; then
        printf 'FAIL: %s --version unexpected first line: %s\n' \
            "${binary}" "${first_line}" >&2
        return 1
    fi

    reported="${first_line#Version: }"
    reported="${reported%% *}"
    if [[ "${reported}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: %s version mismatch: expected=<%s> actual=<%s>\n' \
            "${binary}" "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: %s reports exact version %s\n' "${binary}" "${reported}"
}

test_avifenc_version() {
    local output rc first_line reported

    if ! output="$(avifenc --version 2>&1)"; then
        rc=$?
        printf 'FAIL: avifenc --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    reported="${first_line#Version: }"
    reported="${reported%% *}"

    if [[ "${first_line}" != Version:\ * ]]; then
        printf 'FAIL: avifenc --version unexpected first line: %s\n' "${first_line}" >&2
        return 1
    fi

    if [[ "${reported}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: avifenc version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: avifenc reports exact version %s\n' "${reported}"
}

test_avifdec_version() {
    local output rc first_line reported

    if ! output="$(avifdec --version 2>&1)"; then
        rc=$?
        printf 'FAIL: avifdec --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    reported="${first_line#Version: }"
    reported="${reported%% *}"

    if [[ "${first_line}" != Version:\ * ]]; then
        printf 'FAIL: avifdec --version unexpected first line: %s\n' "${first_line}" >&2
        return 1
    fi

    if [[ "${reported}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: avifdec version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: avifdec reports exact version %s\n' "${reported}"
}

test_encode_decode_roundtrip() {
    local input avif_file png_file output rc info_output header

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }
    input="${WORK_DIR}/input.png"
    avif_file="${WORK_DIR}/output.avif"
    png_file="${WORK_DIR}/decoded.png"

    if ! write_sample_png "${input}"; then
        return 1
    fi

    if output="$(avifenc -q 75 "${input}" "${avif_file}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: avifenc exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${avif_file}" ]]; then
        printf 'FAIL: encoded AVIF missing or empty: %s\n' "${avif_file}" >&2
        return 1
    fi

    if [[ "${output}" != *"Wrote AVIF: ${avif_file}"* ]]; then
        printf 'FAIL: avifenc did not report writing %s: %s\n' \
            "${avif_file}" "${output}" >&2
        return 1
    fi
    printf 'PASS: avifenc encoded PNG to AVIF\n'

    if info_output="$(avifdec --info "${avif_file}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: avifdec --info exited %s: %s\n' "${rc}" "${info_output}" >&2
        return 1
    fi

    if [[ "${info_output}" != *"Image decoded: ${avif_file}"* ]]; then
        printf 'FAIL: avifdec --info did not decode image: %s\n' "${info_output}" >&2
        return 1
    fi

    if [[ "${info_output}" != *" * Resolution     : 8x8"* ]]; then
        printf 'FAIL: avifdec --info did not report 8x8 resolution: %s\n' \
            "${info_output}" >&2
        return 1
    fi
    printf 'PASS: avifdec --info reports decoded 8x8 image\n'

    if output="$(avifdec "${avif_file}" "${png_file}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: avifdec exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${png_file}" ]]; then
        printf 'FAIL: decoded PNG missing or empty: %s\n' "${png_file}" >&2
        return 1
    fi

    header="$(head -c 8 "${png_file}" | base64)"
    if [[ "${header}" != "iVBORw0KGgo=" ]]; then
        printf 'FAIL: decoded file is not a PNG (header base64=<%s>)\n' \
            "${header}" >&2
        return 1
    fi
    printf 'PASS: avifdec decoded AVIF to PNG\n'
}

main() {
    local failures=0

    if ! test_avifenc_version; then
        failures=$((failures + 1))
    fi
    if ! test_avifdec_version; then
        failures=$((failures + 1))
    fi
    if ! test_encode_decode_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
