#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="tesseract"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

write_sample_image() {
    local image_path="$1" rc

    base64 -d > "${image_path}" <<'PNG_B64'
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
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

test_version() {
    local output rc first_line

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" != "tesseract ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<tesseract %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${first_line}"
}

test_list_langs() {
    local output rc line found=0

    if output="$("${BINARY}" --list-langs 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: --list-langs exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    while IFS= read -r line; do
        if [[ "${line}" == "eng" ]]; then
            found=1
        fi
    done <<< "${output}"

    if (( found == 0 )); then
        printf 'FAIL: language eng not listed: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: --list-langs reports eng\n'
}

test_ocr_stdout() {
    local output rc cleaned

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }
    if ! write_sample_image "${WORK_DIR}/sample.png"; then
        return 1
    fi

    if output="$("${BINARY}" "${WORK_DIR}/sample.png" stdout --psm 7 -l eng --dpi 300 2>"${WORK_DIR}/ocr-stderr.txt")"; then
        :
    else
        rc=$?
        printf 'FAIL: OCR to stdout exited %s (stderr: %s)\n' \
            "${rc}" "$(cat "${WORK_DIR}/ocr-stderr.txt" 2>/dev/null)" >&2
        return 1
    fi

    cleaned="${output//[[:space:]]/}"
    if [[ "${cleaned}" != "TESSERACT" ]]; then
        printf 'FAIL: OCR stdout mismatch: expected=<TESSERACT> actual=<%s>\n' \
            "${cleaned}" >&2
        return 1
    fi

    printf 'PASS: OCR to stdout recognized TESSERACT\n'
}

test_ocr_file_output() {
    local rc cleaned out_file

    if [[ -z "${WORK_DIR}" || ! -f "${WORK_DIR}/sample.png" ]]; then
        WORK_DIR="$(mktemp -d)" || {
            printf 'FAIL: could not create temporary directory\n' >&2
            return 1
        }
        if ! write_sample_image "${WORK_DIR}/sample.png"; then
            return 1
        fi
    fi

    out_file="${WORK_DIR}/result.txt"
    if "${BINARY}" "${WORK_DIR}/sample.png" "${WORK_DIR}/result" --psm 7 -l eng --dpi 300 2>"${WORK_DIR}/ocr-file-stderr.txt"; then
        :
    else
        rc=$?
        printf 'FAIL: OCR to file exited %s (stderr: %s)\n' \
            "${rc}" "$(cat "${WORK_DIR}/ocr-file-stderr.txt" 2>/dev/null)" >&2
        return 1
    fi

    if [[ ! -s "${out_file}" ]]; then
        printf 'FAIL: OCR output file missing or empty: %s\n' "${out_file}" >&2
        return 1
    fi

    cleaned="$(<"${out_file}")"
    cleaned="${cleaned//[[:space:]]/}"
    if [[ "${cleaned}" != "TESSERACT" ]]; then
        printf 'FAIL: OCR file output mismatch: expected=<TESSERACT> actual=<%s>\n' \
            "${cleaned}" >&2
        return 1
    fi

    printf 'PASS: OCR output file contains TESSERACT\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_list_langs; then
        failures=$((failures + 1))
    fi
    if ! test_ocr_stdout; then
        failures=$((failures + 1))
    fi
    if ! test_ocr_file_output; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
