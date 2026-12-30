#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""
SERVER_PID=""
SERVER_HOST="127.0.0.1"
SERVER_PORT="18888"

cleanup() {
    if [[ -n "${SERVER_PID}" ]]; then
        kill "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in runtime image\n' >&2
        return 1
    fi

    if output="$(python3 -c 'import tornado; print(tornado.version)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: importing tornado exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: tornado version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_http_protocol() {
    local output rc attempt ready

    WORK_DIR="$(mktemp -d)"

    cat > "${WORK_DIR}/server.py" <<'PY'
import sys

import tornado.ioloop
import tornado.web


class RootHandler(tornado.web.RequestHandler):
    def get(self):
        self.write("tornado-core-ok")


class EchoHandler(tornado.web.RequestHandler):
    def get(self):
        name = self.get_argument("name")
        self.write("hello:" + name)

    def post(self):
        name = self.get_argument("name")
        self.write("posted:" + name)


def main():
    port = int(sys.argv[1])
    app = tornado.web.Application(
        [
            (r"/", RootHandler),
            (r"/echo", EchoHandler),
        ]
    )
    app.listen(port, address="127.0.0.1")
    tornado.ioloop.IOLoop.current().start()


if __name__ == "__main__":
    main()
PY

    python3 "${WORK_DIR}/server.py" "${SERVER_PORT}" \
        >"${WORK_DIR}/server.log" 2>&1 &
    SERVER_PID=$!

    ready=0
    attempt=0
    while (( attempt < 40 )); do
        attempt=$((attempt + 1))
        if python3 - "${SERVER_HOST}" "${SERVER_PORT}" <<'PY' >/dev/null 2>&1
import sys
import urllib.request

host, port = sys.argv[1], sys.argv[2]
with urllib.request.urlopen(
    f"http://{host}:{port}/", timeout=2
) as response:
    if response.status != 200:
        raise RuntimeError(f"unexpected status: {response.status}")
PY
        then
            ready=1
            break
        fi
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: tornado server exited before becoming ready\n' >&2
            cat "${WORK_DIR}/server.log" >&2
            return 1
        fi
        sleep 0.25
    done

    if (( ready == 0 )); then
        printf 'FAIL: tornado server did not become ready within timeout\n' >&2
        cat "${WORK_DIR}/server.log" >&2
        return 1
    fi
    printf 'PASS: tornado HTTP server ready\n'

    if output="$(python3 - "${SERVER_HOST}" "${SERVER_PORT}" 2>&1 <<'PY'
import sys
import urllib.request

host, port = sys.argv[1], sys.argv[2]
with urllib.request.urlopen(
    f"http://{host}:{port}/", timeout=5
) as response:
    print(response.read().decode("utf-8"))
PY
    )"; then
        :
    else
        rc=$?
        printf 'FAIL: GET / request exited %s: %s\n' "${rc}" "${output}" >&2
        cat "${WORK_DIR}/server.log" >&2
        return 1
    fi

    if [[ "${output}" != "tornado-core-ok" ]]; then
        printf 'FAIL: GET / mismatch: expected=<tornado-core-ok> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi
    printf 'PASS: HTTP GET / returned expected body\n'

    if output="$(python3 - "${SERVER_HOST}" "${SERVER_PORT}" 2>&1 <<'PY'
import sys
import urllib.parse
import urllib.request

host, port = sys.argv[1], sys.argv[2]
query = urllib.parse.urlencode({"name": "openeuler"})
with urllib.request.urlopen(
    f"http://{host}:{port}/echo?{query}", timeout=5
) as response:
    print(response.read().decode("utf-8"))
PY
    )"; then
        :
    else
        rc=$?
        printf 'FAIL: GET /echo query request exited %s: %s\n' "${rc}" "${output}" >&2
        cat "${WORK_DIR}/server.log" >&2
        return 1
    fi

    if [[ "${output}" != "hello:openeuler" ]]; then
        printf 'FAIL: GET /echo query mismatch: expected=<hello:openeuler> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi
    printf 'PASS: HTTP GET query argument handled\n'

    if output="$(python3 - "${SERVER_HOST}" "${SERVER_PORT}" 2>&1 <<'PY'
import sys
import urllib.parse
import urllib.request

host, port = sys.argv[1], sys.argv[2]
data = urllib.parse.urlencode({"name": "arm64"}).encode("utf-8")
request = urllib.request.Request(
    f"http://{host}:{port}/echo", data=data, method="POST"
)
with urllib.request.urlopen(request, timeout=5) as response:
    print(response.read().decode("utf-8"))
PY
    )"; then
        :
    else
        rc=$?
        printf 'FAIL: POST /echo request exited %s: %s\n' "${rc}" "${output}" >&2
        cat "${WORK_DIR}/server.log" >&2
        return 1
    fi

    if [[ "${output}" != "posted:arm64" ]]; then
        printf 'FAIL: POST /echo mismatch: expected=<posted:arm64> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi
    printf 'PASS: HTTP POST body argument handled\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_http_protocol; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
