#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="agent-browser"
SESSION="agent-browser-test-$$"
WORK_DIR=""
SESSION_ACTIVE=0
SESSION_CLOSED=0

export AGENT_BROWSER_NO_VERSION_CHECK=1
export AGENT_BROWSER_DEFAULT_TIMEOUT=15000

cleanup() {
    if [[ "${SESSION_ACTIVE}" -eq 1 && "${SESSION_CLOSED}" -eq 0 ]] && command -v "${BINARY}" >/dev/null 2>&1; then
        "${BINARY}" --session "${SESSION}" close >/dev/null 2>&1
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc actual

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    actual="${output#agent-browser }"
    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "agent-browser ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version output format mismatch: expected=<agent-browser %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_browser_workflow() {
    local page title value result output rc

    WORK_DIR="$(mktemp -d)"
    page="${WORK_DIR}/page.html"

    cat > "${page}" <<'HTML'
<!doctype html>
<html>
<head><meta charset="utf-8"><title>Agent Browser Test Page</title></head>
<body>
<h1>Agent Browser Local Test</h1>
<input id="name" type="text" />
<button id="greet" onclick="document.getElementById('result').textContent = 'Hello ' + document.getElementById('name').value">Greet</button>
<div id="result">idle</div>
</body>
</html>
HTML

    SESSION_ACTIVE=1
    if output="$("${BINARY}" --session "${SESSION}" --allow-file-access open "file://${page}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: open local page exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if title="$("${BINARY}" --session "${SESSION}" get title 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: get title exited %s: %s\n' \
            "${rc}" "${title}" >&2
        return 1
    fi
    if [[ "${title}" != "Agent Browser Test Page" ]]; then
        printf 'FAIL: page title mismatch: expected=<%s> actual=<%s>\n' \
            "Agent Browser Test Page" "${title}" >&2
        return 1
    fi

    if output="$("${BINARY}" --session "${SESSION}" fill "#name" "openEuler" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: fill exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if value="$("${BINARY}" --session "${SESSION}" get value "#name" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: get value exited %s: %s\n' \
            "${rc}" "${value}" >&2
        return 1
    fi
    if [[ "${value}" != "openEuler" ]]; then
        printf 'FAIL: input value mismatch: expected=<%s> actual=<%s>\n' \
            "openEuler" "${value}" >&2
        return 1
    fi

    if output="$("${BINARY}" --session "${SESSION}" click "#greet" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: click exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if result="$("${BINARY}" --session "${SESSION}" get text "#result" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: get text exited %s: %s\n' \
            "${rc}" "${result}" >&2
        return 1
    fi
    if [[ "${result}" != "Hello openEuler" ]]; then
        printf 'FAIL: click result mismatch: expected=<%s> actual=<%s>\n' \
            "Hello openEuler" "${result}" >&2
        return 1
    fi

    if output="$("${BINARY}" --session "${SESSION}" close 2>&1)"; then
        SESSION_CLOSED=1
    else
        rc=$?
        printf 'FAIL: close exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    printf 'PASS: local browser workflow (open, fill, click, readback, close)\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_browser_workflow; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
