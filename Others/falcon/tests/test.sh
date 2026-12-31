#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON="python3"
WORK_DIR=""
SERVER_PID=""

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

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local output rc

    if ! command -v "${PYTHON}" >/dev/null 2>&1; then
        fail "python3 not found"
        return 1
    fi

    if output="$("${PYTHON}" -c 'import falcon; print(falcon.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        fail "importing falcon and printing __version__ exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: exact falcon version %s\n' "${output}"
}

wait_for_server() {
    local port_file="$1"
    local attempt

    for ((attempt = 0; attempt < 100; attempt++)); do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            return 1
        fi
        if [[ -s "${port_file}" ]]; then
            if "${PYTHON}" - "${port_file}" >/dev/null 2>&1 <<'PY'
import http.client
import sys

with open(sys.argv[1], 'r', encoding='utf-8') as fh:
    port = int(fh.read().strip())
conn = http.client.HTTPConnection('127.0.0.1', port, timeout=1)
conn.request('GET', '/health')
resp = conn.getresponse()
resp.read()
conn.close()
sys.exit(0 if resp.status == 200 else 1)
PY
            then
                return 0
            fi
        fi
        sleep 0.1
    done
    return 1
}

test_wsgi_http_data_path() {
    local output rc
    local app_file port_file log_file

    WORK_DIR="$(mktemp -d /tmp/falcon-test.XXXXXX)" || {
        fail "cannot create temporary working directory"
        return 1
    }
    app_file="${WORK_DIR}/app.py"
    port_file="${WORK_DIR}/port"
    log_file="${WORK_DIR}/server.log"

    cat > "${app_file}" <<'PY'
import sys

from wsgiref.simple_server import WSGIRequestHandler, make_server

import falcon


class QuietHandler(WSGIRequestHandler):
    def log_message(self, format, *args):
        pass


class HealthResource:
    def on_get(self, req, resp):
        resp.media = {'status': 'ok'}


class ItemsResource:
    def __init__(self, store):
        self.store = store

    def on_get(self, req, resp):
        resp.media = {
            'count': len(self.store),
            'items': sorted(self.store),
        }

    def on_post(self, req, resp):
        data = req.get_media()
        if not isinstance(data, dict) or 'id' not in data or 'value' not in data:
            raise falcon.HTTPBadRequest(title='invalid payload')
        item_id = str(data['id'])
        self.store[item_id] = data['value']
        resp.status = falcon.HTTP_201
        resp.media = {'id': item_id, 'value': self.store[item_id]}


class ItemResource:
    def __init__(self, store):
        self.store = store

    def on_get(self, req, resp, item_id):
        if item_id not in self.store:
            raise falcon.HTTPNotFound()
        resp.media = {'id': item_id, 'value': self.store[item_id]}

    def on_put(self, req, resp, item_id):
        data = req.get_media()
        if not isinstance(data, dict) or 'value' not in data:
            raise falcon.HTTPBadRequest(title='invalid payload')
        self.store[item_id] = data['value']
        resp.status = falcon.HTTP_201
        resp.media = {'id': item_id, 'value': self.store[item_id]}


def main():
    store = {}
    app = falcon.App()
    app.add_route('/health', HealthResource())
    app.add_route('/items', ItemsResource(store))
    app.add_route('/items/{item_id}', ItemResource(store))
    server = make_server(
        '127.0.0.1', 0, app, handler_class=QuietHandler
    )
    with open(sys.argv[1], 'w', encoding='utf-8') as fh:
        fh.write(str(server.server_address[1]))
        fh.flush()
    server.serve_forever()


if __name__ == '__main__':
    main()
PY

    "${PYTHON}" "${app_file}" "${port_file}" >"${log_file}" 2>&1 &
    SERVER_PID=$!

    if ! wait_for_server "${port_file}"; then
        fail "falcon WSGI server did not become ready: $(cat "${log_file}" 2>/dev/null)"
        return 1
    fi
    printf 'PASS: falcon WSGI application started and answered /health\n'

    if output="$("${PYTHON}" - "${port_file}" 2>&1 <<'PY'
import http.client
import json
import sys
from urllib.parse import quote

with open(sys.argv[1], 'r', encoding='utf-8') as fh:
    port = int(fh.read().strip())


def request(method, path, payload=None):
    body = None
    headers = {}
    if payload is not None:
        body = json.dumps(payload).encode('utf-8')
        headers['Content-Type'] = 'application/json'
    conn = http.client.HTTPConnection('127.0.0.1', port, timeout=5)
    conn.request(method, path, body=body, headers=headers)
    resp = conn.getresponse()
    raw = resp.read()
    content_type = resp.getheader('Content-Type', '')
    status = resp.status
    conn.close()
    return status, content_type, raw


status, content_type, raw = request('GET', '/health')
assert status == 200, (status, raw)
assert json.loads(raw.decode('utf-8')) == {'status': 'ok'}, raw
assert content_type.startswith('application/json'), content_type

status, content_type, raw = request('GET', '/items')
assert status == 200, (status, raw)
assert json.loads(raw.decode('utf-8')) == {'count': 0, 'items': []}, raw

item_path = '/items/' + quote('alpha', safe='')
status, _, raw = request('PUT', item_path, {'value': 'first'})
assert status == 201, (status, raw)
assert json.loads(raw.decode('utf-8')) == {
    'id': 'alpha', 'value': 'first'
}, raw

status, _, raw = request('GET', item_path)
assert status == 200, (status, raw)
assert json.loads(raw.decode('utf-8')) == {
    'id': 'alpha', 'value': 'first'
}, raw

status, _, raw = request('POST', '/items', {'id': 'beta', 'value': 'second'})
assert status == 201, (status, raw)
assert json.loads(raw.decode('utf-8')) == {
    'id': 'beta', 'value': 'second'
}, raw

status, _, raw = request('GET', '/items')
assert status == 200, (status, raw)
assert json.loads(raw.decode('utf-8')) == {
    'count': 2, 'items': ['alpha', 'beta']
}, raw

status, _, raw = request('GET', '/items/' + quote('missing', safe=''))
assert status == 404, (status, raw)

print('CORE_HTTP_OK')
PY
)"; then
        rc=0
    else
        rc=$?
    fi

    if (( rc != 0 )); then
        fail "falcon REST CRUD HTTP flow exited ${rc}: ${output}; server log: $(cat "${log_file}" 2>/dev/null)"
        return 1
    fi

    if [[ "${output}" != "CORE_HTTP_OK" ]]; then
        fail "unexpected REST flow output: <${output}>"
        return 1
    fi

    printf 'PASS: REST create/read/update/list and 404 over real HTTP\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_wsgi_http_data_path; then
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
