#!/bin/bash
# KunpengTest functional test for rinetd.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# rinetd is a lightweight TCP port redirection server. The image is built from
# upstream https://github.com/samhocevar/rinetd (tag v${EXPECTED_VERSION}) and
# keeps the build toolchain (gcc/make) as well as the installed `rinetd`
# binary. Version evidence is the real `rinetd --version` output
# ("rinetd <PACKAGE_VERSION>", where PACKAGE_VERSION comes from
# AC_INIT(rinetd, <version>, ...)); the functional test starts the server and
# verifies a real TCP write/read path through a forwarding rule.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
SERVER_PID=""
RINETD_PID=""

cleanup() {
    [ -n "${RINETD_PID}" ] && kill "${RINETD_PID}" 2>/dev/null
    [ -n "${SERVER_PID}" ] && kill "${SERVER_PID}" 2>/dev/null
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

find_bin() {
    local name="$1" p
    command -v "${name}" 2>/dev/null && return 0
    for p in /usr/local/sbin/"${name}" /usr/sbin/"${name}" /sbin/"${name}" \
             /usr/local/bin/"${name}" /usr/bin/"${name}" /bin/"${name}"; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_version() {
    local bin out expected
    bin="$(find_bin "rinetd")"
    if [ -z "${bin}" ]; then
        printf 'FAIL: rinetd binary not found\n'
        return 1
    fi
    out="$("${bin}" --version 2>&1 || true)"
    expected="rinetd ${EXPECTED_VERSION}"
    version="${out#rinetd }"
    if [ "${version}" = "${EXPECTED_VERSION}" ] && [ "${out}" = "${expected}" ]; then
        printf 'PASS: exact rinetd version %s\n' "${version}"
        return 0
    fi
    printf 'FAIL: expected <%s>, got <%s>\n' "${expected}" "${out}"
    return 1
}

test_forward() {
    local bin probe src payload bind_port target_port conf i resp
    bin="$(find_bin "rinetd")"
    if [ -z "${bin}" ]; then
        printf 'FAIL: rinetd binary not found\n'
        return 1
    fi
    if ! command -v gcc >/dev/null 2>&1; then
        printf 'FATAL: gcc not found, cannot build TCP probe helper\n'
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/rinetd-test.XXXXXX")"
    probe="${WORKDIR}/probe"
    src="${WORKDIR}/probe.c"

    cat > "${src}" <<'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

static void die(const char *m) { perror(m); _exit(1); }

static int tcp_listen(int port) {
    int s = socket(AF_INET, SOCK_STREAM, 0);
    if (s < 0) die("socket");
    int one = 1;
    setsockopt(s, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
    struct sockaddr_in a;
    memset(&a, 0, sizeof(a));
    a.sin_family = AF_INET;
    a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    a.sin_port = htons((unsigned short)port);
    if (bind(s, (struct sockaddr *)&a, sizeof(a)) < 0) die("bind");
    if (listen(s, 64) < 0) die("listen");
    return s;
}

static int tcp_connect(int port) {
    int s = socket(AF_INET, SOCK_STREAM, 0);
    if (s < 0) die("socket");
    struct sockaddr_in a;
    memset(&a, 0, sizeof(a));
    a.sin_family = AF_INET;
    a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    a.sin_port = htons((unsigned short)port);
    if (connect(s, (struct sockaddr *)&a, sizeof(a)) < 0) die("connect");
    return s;
}

int main(int argc, char **argv) {
    if (argc < 3) return 2;
    int port = atoi(argv[2]);

    if (strcmp(argv[1], "server") == 0) {
        int s = tcp_listen(port);
        for (;;) {
            int c = accept(s, NULL, NULL);
            if (c < 0) continue;
            char buf[4096];
            ssize_t total = 0, n;
            while (total < (ssize_t)sizeof(buf) - 1) {
                n = recv(c, buf + total, sizeof(buf) - 1 - total, 0);
                if (n <= 0) break;
                total += n;
                if (memchr(buf, '\n', (size_t)total) != NULL) break;
            }
            if (total > 0) {
                ssize_t off = 0;
                while (off < total) {
                    n = send(c, buf + off, total - off, 0);
                    if (n <= 0) break;
                    off += n;
                }
            }
            close(c);
        }
    } else if (strcmp(argv[1], "client") == 0) {
        if (argc < 4) return 2;
        const char *payload = argv[3];
        char line[4096];
        int len = snprintf(line, sizeof(line), "%s\n", payload);
        int s = tcp_connect(port);
        ssize_t off = 0, n;
        while (off < len) {
            n = send(s, line + off, (size_t)(len - off), 0);
            if (n <= 0) break;
            off += n;
        }
        char buf[4096];
        ssize_t total = 0;
        while (total < (ssize_t)sizeof(buf) - 1 &&
               (n = recv(s, buf + total, sizeof(buf) - 1 - total, 0)) > 0) {
            total += n;
        }
        if (total > 0) {
            buf[total] = '\0';
            printf("%s", buf);
        }
        close(s);
        return 0;
    }
    return 2;
}
EOF

    if ! gcc -o "${probe}" "${src}" >/dev/null 2>&1; then
        printf 'FAIL: could not compile TCP probe helper\n'
        return 1
    fi

    bind_port=$((20000 + ($$ % 20000)))
    target_port=$((bind_port + 1))
    payload="rinetd-forward-probe-ok"

    "${probe}" server "${target_port}" >"${WORKDIR}/server.log" 2>&1 &
    SERVER_PID=$!

    conf="${WORKDIR}/rinetd.conf"
    printf '%s %s %s %s\n' "127.0.0.1" "${bind_port}" "127.0.0.1" "${target_port}" > "${conf}"

    "${bin}" -f -c "${conf}" >"${WORKDIR}/rinetd.log" 2>&1 &
    RINETD_PID=$!

    resp=""
    i=0
    while [ "${i}" -lt 30 ]; do
        resp="$("${probe}" client "${bind_port}" "${payload}" 2>/dev/null || true)"
        if [ "${resp}" = "${payload}" ]; then
            break
        fi
        i=$((i + 1))
        sleep 1
    done

    if [ "${resp}" = "${payload}" ]; then
        printf 'PASS: TCP forward 127.0.0.1:%s -> 127.0.0.1:%s echoed <%s>\n' \
            "${bind_port}" "${target_port}" "${resp}"
        return 0
    fi

    printf 'FAIL: forwarding 127.0.0.1:%s -> 127.0.0.1:%s got <%s>\n' \
        "${bind_port}" "${target_port}" "${resp}"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_forward || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
