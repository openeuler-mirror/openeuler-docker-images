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

compile_probe() {
    local source_file="$1"
    local output_file="$2"
    local output rc

    if output="$(gcc -std=c11 -Wall -Wextra -I/usr/local/include \
        "${source_file}" -L/usr/local/lib -Wl,-rpath,/usr/local/lib \
        -lzmq -o "${output_file}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: compiling %s exited %s: %s\n' \
            "${source_file}" "${rc}" "${output}" >&2
        return 1
    fi
}

test_version() {
    local source_file output binary rc

    WORK_DIR="$(mktemp -d)"
    source_file="${WORK_DIR}/version_probe.c"
    binary="${WORK_DIR}/version_probe"

    cat > "${source_file}" <<'EOF'
#include <stdio.h>
#include <zmq.h>

int main(void) {
    int major = 0;
    int minor = 0;
    int patch = 0;

    zmq_version(&major, &minor, &patch);
    printf("%d.%d.%d\n", major, minor, patch);
    return 0;
}
EOF

    if ! compile_probe "${source_file}" "${binary}"; then
        return 1
    fi

    if output="$("${binary}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: libzmq reports exact version: %s\n' "${output}"
}

test_reqrep_protocol() {
    local source_file output binary rc

    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)"
    fi
    source_file="${WORK_DIR}/reqrep_probe.c"
    binary="${WORK_DIR}/reqrep_probe"

    cat > "${source_file}" <<'EOF'
#include <stdio.h>
#include <string.h>
#include <zmq.h>

int main(void) {
    void *ctx = zmq_ctx_new();
    void *rep;
    void *req;
    int timeout = 5000;
    char endpoint[256];
    size_t endpoint_len = sizeof(endpoint);
    const char *request = "ping-zeromq";
    const char *reply = "pong-ok";
    char req_buf[256];
    char rep_buf[256];
    int req_len;
    int rep_len;

    if (ctx == NULL) {
        fprintf(stderr, "zmq_ctx_new failed\n");
        return 10;
    }

    rep = zmq_socket(ctx, ZMQ_REP);
    req = zmq_socket(ctx, ZMQ_REQ);
    if (rep == NULL || req == NULL) {
        fprintf(stderr, "zmq_socket failed\n");
        return 11;
    }

    if (zmq_setsockopt(rep, ZMQ_RCVTIMEO, &timeout, sizeof(timeout)) != 0 ||
        zmq_setsockopt(rep, ZMQ_SNDTIMEO, &timeout, sizeof(timeout)) != 0 ||
        zmq_setsockopt(req, ZMQ_RCVTIMEO, &timeout, sizeof(timeout)) != 0 ||
        zmq_setsockopt(req, ZMQ_SNDTIMEO, &timeout, sizeof(timeout)) != 0) {
        fprintf(stderr, "zmq_setsockopt timeout failed\n");
        return 12;
    }

    if (zmq_bind(rep, "tcp://127.0.0.1:*") != 0) {
        fprintf(stderr, "zmq_bind failed: %s\n", zmq_strerror(zmq_errno()));
        return 13;
    }

    if (zmq_getsockopt(rep, ZMQ_LAST_ENDPOINT, endpoint, &endpoint_len) != 0) {
        fprintf(stderr, "zmq_getsockopt LAST_ENDPOINT failed\n");
        return 14;
    }

    if (zmq_connect(req, endpoint) != 0) {
        fprintf(stderr, "zmq_connect failed: %s\n", zmq_strerror(zmq_errno()));
        return 15;
    }

    if (zmq_send(req, request, strlen(request), 0) < 0) {
        fprintf(stderr, "zmq_send request failed: %s\n", zmq_strerror(zmq_errno()));
        return 16;
    }

    memset(req_buf, 0, sizeof(req_buf));
    req_len = zmq_recv(rep, req_buf, sizeof(req_buf) - 1, 0);
    if (req_len < 0) {
        fprintf(stderr, "zmq_recv request failed: %s\n", zmq_strerror(zmq_errno()));
        return 17;
    }
    if ((size_t)req_len != strlen(request) ||
        memcmp(req_buf, request, (size_t)req_len) != 0) {
        fprintf(stderr, "request payload mismatch: <%s>\n", req_buf);
        return 18;
    }

    if (zmq_send(rep, reply, strlen(reply), 0) < 0) {
        fprintf(stderr, "zmq_send reply failed: %s\n", zmq_strerror(zmq_errno()));
        return 19;
    }

    memset(rep_buf, 0, sizeof(rep_buf));
    rep_len = zmq_recv(req, rep_buf, sizeof(rep_buf) - 1, 0);
    if (rep_len < 0) {
        fprintf(stderr, "zmq_recv reply failed: %s\n", zmq_strerror(zmq_errno()));
        return 20;
    }
    if ((size_t)rep_len != strlen(reply) ||
        memcmp(rep_buf, reply, (size_t)rep_len) != 0) {
        fprintf(stderr, "reply payload mismatch: <%s>\n", rep_buf);
        return 21;
    }

    zmq_close(req);
    zmq_close(rep);
    zmq_ctx_term(ctx);

    printf("REQREP_OK request=<%s> reply=<%s>\n", request, reply);
    return 0;
}
EOF

    if ! compile_probe "${source_file}" "${binary}"; then
        return 1
    fi

    if output="$("${binary}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: REQ/REP probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != 'REQREP_OK request=<ping-zeromq> reply=<pong-ok>' ]]; then
        printf 'FAIL: unexpected REQ/REP output: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: REQ/REP message exchange over TCP: %s\n' "${output}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_reqrep_protocol; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
