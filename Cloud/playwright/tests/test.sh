#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="playwright"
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

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "Version ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<Version %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_render_screenshot() {
    local output rc size png_sig png_dims page shot

    WORK_DIR="$(mktemp -d)"
    page="${WORK_DIR}/page.html"
    shot="${WORK_DIR}/shot.png"

    printf '%s\n' \
        '<!DOCTYPE html>' \
        '<html><head><meta charset="utf-8"><title>Playwright Test</title></head>' \
        '<body style="margin:0;background:#00ff00">' \
        '<h1 id="pw" style="color:#000000">Playwright functional test</h1>' \
        '</body></html>' > "${page}"

    if output="$("${BINARY}" screenshot \
        --browser chromium \
        --timeout 30000 \
        --viewport-size "640, 480" \
        --wait-for-selector "#pw" \
        "file://${page}" "${shot}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: screenshot command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${shot}" ]]; then
        printf 'FAIL: screenshot file missing or empty: %s\n' "${shot}" >&2
        return 1
    fi

    size="$(wc -c < "${shot}" | tr -d '[:space:]')"
    if [[ "${size}" -lt 500 ]]; then
        printf 'FAIL: screenshot unexpectedly small: %s bytes\n' "${size}" >&2
        return 1
    fi

    png_sig="$(od -An -tx1 -N8 "${shot}" | tr -d '[:space:]')"
    if [[ "${png_sig}" != "89504e470d0a1a0a" ]]; then
        printf 'FAIL: screenshot is not a PNG (signature=%s)\n' "${png_sig}" >&2
        return 1
    fi

    png_dims="$(od -An -tx1 -j16 -N8 "${shot}" | tr -d '[:space:]')"
    if [[ "${png_dims}" != "00000280000001e0" ]]; then
        printf 'FAIL: screenshot dimensions mismatch: expected 640x480, got IHDR bytes %s\n' \
            "${png_dims}" >&2
        return 1
    fi

    printf 'PASS: chromium rendered local page to 640x480 PNG screenshot (%s bytes)\n' "${size}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_render_screenshot; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
