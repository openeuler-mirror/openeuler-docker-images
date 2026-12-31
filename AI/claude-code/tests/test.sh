#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""
APP_PID=""

cleanup() {
    if [[ -n "${APP_PID}" ]] && kill -0 "${APP_PID}" 2>/dev/null; then
        kill "${APP_PID}" 2>/dev/null || true
        wait "${APP_PID}" 2>/dev/null || true
    fi
    pkill -x ollama 2>/dev/null || true
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_claude_version() {
    local output

    if ! command -v claude >/dev/null 2>&1; then
        printf 'FAIL: claude binary not found in PATH\n' >&2
        return 1
    fi

    if ! output="$(claude --version 2>&1)"; then
        printf 'FAIL: claude --version failed: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION} (Claude Code)" ]]; then
        printf 'FAIL: claude version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION} (Claude Code)" "${output}" >&2
        return 1
    fi

    printf 'PASS: claude exact version: %s\n' "${output}"
}

test_ollama_service() {
    local i ready=0 version_json tags_json version

    if [[ ! -x /root/entrypoint.sh ]]; then
        printf 'FAIL: entrypoint script not found at /root/entrypoint.sh\n' >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary workspace\n' >&2
        return 1
    }

    /root/entrypoint.sh sleep infinity >"${WORK_DIR}/entrypoint.log" 2>&1 &
    APP_PID=$!

    for ((i = 0; i < 60; i++)); do
        if version_json="$(curl -fsS --max-time 2 http://127.0.0.1:11434/api/version 2>/dev/null)"; then
            ready=1
            break
        fi
        version_json=""
        if ! kill -0 "${APP_PID}" 2>/dev/null; then
            printf 'FAIL: entrypoint exited before ollama became ready\n' >&2
            tail -n 50 "${WORK_DIR}/entrypoint.log" >&2
            return 1
        fi
        sleep 1
    done

    if [[ "${ready}" -ne 1 ]]; then
        printf 'FAIL: ollama API did not become ready\n' >&2
        tail -n 50 "${WORK_DIR}/entrypoint.log" >&2
        return 1
    fi

    version="$(printf '%s' "${version_json}" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("version", ""))' 2>/dev/null)"
    if [[ -z "${version}" ]]; then
        printf 'FAIL: ollama /api/version returned no version: %s\n' "${version_json}" >&2
        return 1
    fi

    if ! tags_json="$(curl -fsS --max-time 5 http://127.0.0.1:11434/api/tags 2>/dev/null)"; then
        printf 'FAIL: ollama /api/tags request failed\n' >&2
        return 1
    fi

    if ! printf '%s' "${tags_json}" | python3 -c 'import json,sys; data=json.load(sys.stdin); assert isinstance(data.get("models"), list)' 2>/dev/null; then
        printf 'FAIL: ollama /api/tags returned unexpected payload: %s\n' "${tags_json}" >&2
        return 1
    fi

    printf 'PASS: ollama service ready (version %s) and /api/tags reachable\n' "${version}"
}

main() {
    local failures=0

    if ! test_claude_version; then
        failures=$((failures + 1))
    fi
    if ! test_ollama_service; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
