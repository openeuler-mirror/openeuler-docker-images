#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
SERVER_PID=""
export PKG_CONFIG_PATH="/usr/local/lib/pkgconfig:/usr/local/lib64/pkgconfig${PKG_CONFIG_PATH:+:${PKG_CONFIG_PATH}}"

cleanup() {
    if [[ -n "${SERVER_PID}" ]]; then
        kill "${SERVER_PID}" 2>/dev/null || true
        wait "${SERVER_PID}" 2>/dev/null || true
    fi
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local output rc

    if ! command -v pkg-config >/dev/null 2>&1; then
        fail "pkg-config not found"
        return 1
    fi

    if output="$(pkg-config --modversion fcgi 2>&1)"; then
        :
    else
        rc=$?
        fail "pkg-config --modversion fcgi exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: pkg-config reports fcgi %s\n' "${output}"
}

test_fastcgi_request() {
    local src="${WORKDIR}/echo_app.c"
    local bin="${WORKDIR}/echo_app"
    local sock="${WORKDIR}/fcgi.sock"
    local output rc flags
    local -a flag_array

    if ! command -v gcc >/dev/null 2>&1; then
        fail "gcc not found"
        return 1
    fi
    if ! command -v cgi-fcgi >/dev/null 2>&1; then
        fail "cgi-fcgi not found"
        return 1
    fi

    cat > "${src}" <<'EOF'
#include <fcgiapp.h>
#include <stdio.h>

int main(int argc, char **argv)
{
    FCGX_Request request;
    int listen_fd;

    if (argc != 2) {
        return 2;
    }
    if (FCGX_Init() != 0) {
        return 3;
    }
    listen_fd = FCGX_OpenSocket(argv[1], 16);
    if (listen_fd < 0) {
        return 4;
    }
    if (FCGX_InitRequest(&request, listen_fd, 0) != 0) {
        return 5;
    }
    if (FCGX_Accept_r(&request) < 0) {
        return 6;
    }
    FCGX_FPrintF(request.out,
        "Content-Type: text/plain\r\n\r\nHello from fcgi\n");
    FCGX_Finish_r(&request);
    return 0;
}
EOF

    if flags="$(pkg-config --cflags --libs fcgi 2>&1)"; then
        :
    else
        rc=$?
        fail "pkg-config --cflags --libs fcgi exited ${rc}: ${flags}"
        return 1
    fi
    read -r -a flag_array <<< "${flags}"

    if output="$(gcc -o "${bin}" "${src}" "${flag_array[@]}" 2>&1)"; then
        :
    else
        rc=$?
        fail "compiling/linking against libfcgi failed (exit ${rc}): ${output}"
        return 1
    fi

    "${bin}" "${sock}" >"${WORKDIR}/server.log" 2>&1 &
    SERVER_PID=$!

    for _ in $(seq 1 50); do
        if [[ -S "${sock}" ]]; then
            break
        fi
        sleep 0.1
    done
    if [[ ! -S "${sock}" ]]; then
        fail "FastCGI application did not create socket ${sock}: $(cat "${WORKDIR}/server.log")"
        return 1
    fi

    if output="$(REQUEST_METHOD=GET SCRIPT_NAME=/echo QUERY_STRING= \
        SERVER_PROTOCOL=HTTP/1.1 GATEWAY_INTERFACE=CGI/1.1 \
        SERVER_SOFTWARE=test REMOTE_ADDR=127.0.0.1 REMOTE_PORT=12345 \
        SERVER_ADDR=127.0.0.1 SERVER_PORT=80 SERVER_NAME=localhost \
        REQUEST_URI=/echo DOCUMENT_ROOT=/tmp CONTENT_TYPE= CONTENT_LENGTH= \
        cgi-fcgi -bind -connect "${sock}" </dev/null 2>&1)"; then
        :
    else
        rc=$?
        fail "cgi-fcgi request exited ${rc}: ${output}"
        return 1
    fi

    rc=0
    wait "${SERVER_PID}" || rc=$?
    SERVER_PID=""
    if (( rc != 0 )); then
        fail "FastCGI application exited ${rc}: $(cat "${WORKDIR}/server.log")"
        return 1
    fi

    if [[ "${output}" != *"Content-Type: text/plain"* || "${output}" != *"Hello from fcgi"* ]]; then
        fail "unexpected FastCGI response: ${output}"
        return 1
    fi

    printf 'PASS: compiled FastCGI application answered cgi-fcgi request\n'
}

main() {
    local failures=0

    if ! WORKDIR="$(mktemp -d)"; then
        printf 'FAIL: cannot create temporary working directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_fastcgi_request; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
