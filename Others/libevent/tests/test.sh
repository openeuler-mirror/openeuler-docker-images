#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

GCC_BIN="gcc"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
        WORK_DIR=""
    fi
}
trap cleanup EXIT

compile_probe() {
    local src="$1"
    local bin="$2"
    local err="${WORK_DIR}/$(basename "${bin}").compile.err"

    if ! "${GCC_BIN}" -I/usr/include "${src}" -L/usr/lib -levent -o "${bin}" 2>"${err}"; then
        printf 'FAIL: failed to compile %s: %s\n' \
            "$(basename "${src}")" "$(cat "${err}")" >&2
        return 1
    fi
    return 0
}

test_version() {
    local src="${WORK_DIR}/version_probe.c"
    local bin="${WORK_DIR}/version_probe"
    local out rc expected_version

    case "${EXPECTED_VERSION}" in
        *-stable) expected_version="${EXPECTED_VERSION}" ;;
        *) expected_version="${EXPECTED_VERSION}-stable" ;;
    esac

    cat > "${src}" <<'EOF'
#include <stdio.h>
#include <event2/event.h>

int main(void)
{
    printf("%s\n", event_get_version());
    return 0;
}
EOF
    if ! compile_probe "${src}" "${bin}"; then
        return 1
    fi
    if out="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version probe exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi
    if [[ "${out}" != "${expected_version}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_version}" "${out}" >&2
        return 1
    fi
    printf 'PASS: exact libevent version: %s\n' "${out}"
    return 0
}

test_event_loop() {
    local src="${WORK_DIR}/event_loop_probe.c"
    local bin="${WORK_DIR}/event_loop_probe"
    local out rc

    cat > "${src}" <<'EOF'
#include <stdio.h>
#include <unistd.h>
#include <event2/event.h>

static int fired = 0;

static void timeout_cb(evutil_socket_t fd, short what, void *arg)
{
    struct event_base *base = (struct event_base *)arg;
    (void)fd;
    (void)what;
    fired = 1;
    event_base_loopbreak(base);
}

int main(void)
{
    struct event_base *base = NULL;
    struct event *ev = NULL;
    struct timeval tv = { 0, 10000 };
    int rc = 1;

    alarm(10);
    base = event_base_new();
    if (base == NULL) {
        goto done;
    }
    ev = evtimer_new(base, timeout_cb, base);
    if (ev == NULL) {
        goto done;
    }
    if (evtimer_add(ev, &tv) < 0) {
        goto done;
    }
    if (event_base_dispatch(base) != 0) {
        goto done;
    }
    printf("fired=%d\n", fired);
    rc = (fired == 1) ? 0 : 1;

done:
    if (ev != NULL) {
        event_free(ev);
    }
    if (base != NULL) {
        event_base_free(base);
    }
    return rc;
}
EOF
    if ! compile_probe "${src}" "${bin}"; then
        return 1
    fi
    if out="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: event loop probe exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi
    if [[ "${out}" != "fired=1" ]]; then
        printf 'FAIL: unexpected event loop output: expected=<fired=1> actual=<%s>\n' \
            "${out}" >&2
        return 1
    fi
    printf 'PASS: event loop timeout callback fired\n'
    return 0
}

test_fd_event_io() {
    local src="${WORK_DIR}/fd_io_probe.c"
    local bin="${WORK_DIR}/fd_io_probe"
    local out rc

    cat > "${src}" <<'EOF'
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <unistd.h>
#include <event2/event.h>

static char received[64];
static ssize_t received_len = -1;

static void read_cb(evutil_socket_t fd, short what, void *arg)
{
    struct event_base *base = (struct event_base *)arg;
    (void)what;
    received_len = recv(fd, received, sizeof(received) - 1, 0);
    if (received_len > 0) {
        received[received_len] = '\0';
    }
    event_base_loopbreak(base);
}

int main(void)
{
    struct event_base *base = NULL;
    struct event *ev = NULL;
    int sv[2] = { -1, -1 };
    const char *payload = "libevent-fd-io";
    size_t payload_len = strlen(payload);
    int rc = 1;

    alarm(10);
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, sv) != 0) {
        goto done;
    }
    base = event_base_new();
    if (base == NULL) {
        goto done;
    }
    ev = event_new(base, sv[0], EV_READ, read_cb, base);
    if (ev == NULL) {
        goto done;
    }
    if (event_add(ev, NULL) != 0) {
        goto done;
    }
    if (send(sv[1], payload, payload_len, 0) != (ssize_t)payload_len) {
        goto done;
    }
    if (event_base_dispatch(base) != 0) {
        goto done;
    }
    if (received_len != (ssize_t)payload_len) {
        goto done;
    }
    if (memcmp(received, payload, payload_len) != 0) {
        goto done;
    }
    printf("received=%s\n", received);
    rc = 0;

done:
    if (sv[0] >= 0) {
        close(sv[0]);
    }
    if (sv[1] >= 0) {
        close(sv[1]);
    }
    if (ev != NULL) {
        event_free(ev);
    }
    if (base != NULL) {
        event_base_free(base);
    }
    return rc;
}
EOF
    if ! compile_probe "${src}" "${bin}"; then
        return 1
    fi
    if out="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: fd I/O probe exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi
    if [[ "${out}" != "received=libevent-fd-io" ]]; then
        printf 'FAIL: unexpected fd I/O output: expected=<received=libevent-fd-io> actual=<%s>\n' \
            "${out}" >&2
        return 1
    fi
    printf 'PASS: event_base dispatched readable descriptor and read expected payload\n'
    return 0
}

main() {
    local failures=0

    if ! command -v "${GCC_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: required compiler not found: %s\n' "${GCC_BIN}" >&2
        printf 'TESTS_FAILED: 1 failure(s)\n' >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/libevent-test.XXXXXX")" || {
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    }

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_event_loop; then
        failures=$((failures + 1))
    fi
    if ! test_fd_event_io; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi
    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
