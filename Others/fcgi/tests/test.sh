#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="cgi-fcgi"
WORK_DIR=""
SERVER_PID=""

cleanup() {
    if [[ -n "${SERVER_PID}" ]]; then
        kill "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
        SERVER_PID=""
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
        WORK_DIR=""
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v pkg-config >/dev/null 2>&1; then
        printf 'FAIL: pkg-config not found in runtime image\n' >&2
        return 1
    fi

    if output="$(pkg-config --modversion fcgi 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --modversion fcgi exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact fcgi version: %s\n' "${output}"
}

test_fcgi_roundtrip() {
    local src bin sock output rc payload payload2 cflags libs
    local i ready=0

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi
    if ! command -v gcc >/dev/null 2>&1; then
        printf 'FAIL: gcc not found in runtime image\n' >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/fcgi-test.XXXXXX")"
    src="${WORK_DIR}/echo_app.c"
    bin="${WORK_DIR}/echo_app"
    sock="${WORK_DIR}/fcgi.sock"

    cat > "${src}" <<'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <fcgi_stdio.h>

int main(void)
{
    while (FCGI_Accept() >= 0) {
        const char *cl = getenv("CONTENT_LENGTH");
        const char *rm = getenv("REQUEST_METHOD");
        long len = cl != NULL ? strtol(cl, NULL, 10) : 0;
        long i;

        printf("Content-type: text/plain\r\n\r\n");
        printf("METHOD=%s\n", rm != NULL ? rm : "(null)");
        printf("BODY=");
        for (i = 0; i < len; i++) {
            int ch = getchar();
            if (ch < 0) {
                break;
            }
            putchar(ch);
        }
        printf("\n");
    }
    return 0;
}
EOF

    if ! cflags="$(pkg-config --cflags fcgi 2>&1)"; then
        rc=$?
        printf 'FAIL: pkg-config --cflags fcgi exited %s: %s\n' \
            "${rc}" "${cflags}" >&2
        return 1
    fi
    if ! libs="$(pkg-config --libs fcgi 2>&1)"; then
        rc=$?
        printf 'FAIL: pkg-config --libs fcgi exited %s: %s\n' \
            "${rc}" "${libs}" >&2
        return 1
    fi
    # shellcheck disable=SC2086
    if ! output="$(gcc "${src}" ${cflags} ${libs} -o "${bin}" 2>&1)"; then
        rc=$?
        printf 'FAIL: compiling FastCGI probe failed (%s): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    "${BINARY}" -start -supervise -connect "${sock}" "${bin}" 1 &
    SERVER_PID=$!

    for ((i = 0; i < 100; i++)); do
        if [[ -S "${sock}" ]]; then
            ready=1
            break
        fi
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: cgi-fcgi supervisor exited before socket became ready\n' >&2
            return 1
        fi
        sleep 0.1
    done
    if [[ "${ready}" -ne 1 ]]; then
        printf 'FAIL: FastCGI socket did not become ready: %s\n' "${sock}" >&2
        return 1
    fi

    payload="fcgi-roundtrip-payload-42"
    if ! output="$(printf '%s' "${payload}" | \
            CONTENT_LENGTH="${#payload}" REQUEST_METHOD=POST \
            "${BINARY}" -bind -connect "${sock}" 2>&1)"; then
        rc=$?
        printf 'FAIL: cgi-fcgi -bind request exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *"METHOD=POST"* ]]; then
        printf 'FAIL: request method not forwarded to FastCGI app: %s\n' \
            "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *"BODY=${payload}"* ]]; then
        printf 'FAIL: request body round-trip mismatch: %s\n' "${output}" >&2
        return 1
    fi

    payload2="second-request-99"
    if ! output="$(printf '%s' "${payload2}" | \
            CONTENT_LENGTH="${#payload2}" REQUEST_METHOD=PUT \
            "${BINARY}" -bind -connect "${sock}" 2>&1)"; then
        rc=$?
        printf 'FAIL: second cgi-fcgi -bind request exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *"METHOD=PUT"* ]]; then
        printf 'FAIL: second request method not forwarded: %s\n' \
            "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *"BODY=${payload2}"* ]]; then
        printf 'FAIL: second request body round-trip mismatch: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: cgi-fcgi start/bind FastCGI protocol round-trip with libfcgi\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_fcgi_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
