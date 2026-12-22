#!/bin/bash
# KunpengTest functional test for JoySafety safety-api.
#
# The harness runs this script inside the image with --entrypoint bash, so the
# image ENTRYPOINT does not start the service. This script launches the same
# Java service command in the background, provides a local stub for the
# upstream safety-admin dynamic-config endpoint (DynamicConfigService loads
# configuration during @PostConstruct), waits for /basic/healthcheck, and then
# exercises the real /llmsec/api/defense/v2/{accessKey} HTTP data path.

set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

JAR="/work/LlmSecDefenseApi.jar"
APP_PORT="8007"
BASE_URL="http://127.0.0.1:${APP_PORT}"

WORKDIR=""
SERVER_PID=""
MOCK_PID=""
MOCK_PORT=""
PROBE_FILE=""

cleanup() {
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
        SERVER_PID=""
    fi
    if [ -n "${MOCK_PID}" ]; then
        kill "${MOCK_PID}" 2>/dev/null
        wait "${MOCK_PID}" 2>/dev/null
        MOCK_PID=""
    fi
    if [ -n "${PROBE_FILE}" ]; then
        rm -f "${PROBE_FILE}"
        PROBE_FILE=""
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

ensure_workdir() {
    if [ -z "${WORKDIR}" ] || [ ! -d "${WORKDIR}" ]; then
        WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/joysafety-test.XXXXXX")" || return 1
    fi
    return 0
}

write_mock_server() {
    cat > "${WORKDIR}/mock_admin.py" <<'PY'
import json
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer

CONFIG_RESPONSE = {
    "code": 0,
    "message": "success",
    "cost": 0,
    "data": {
        "confs": [
            {
                "businessConf": {
                    "name": "testapp1",
                    "desc": "test business",
                    "type": "toC",
                    "accessKey": "testapp1",
                    "secretKey": "test-secret",
                    "expireSeconds": 300,
                    "qpsLimit": 100,
                    "qpsLimits": {},
                    "accessTargets": [],
                    "chainRootId": "start",
                    "robotCheckConf": {
                        "unit": "message_single",
                        "checkNum": 1,
                        "timeoutMilliseconds": 5000000,
                        "adaptivePauseMilliseconds": 50,
                    },
                    "userCheckConf": {
                        "unit": "message_single",
                        "checkNum": 1,
                        "timeoutMilliseconds": 5000000,
                        "adaptivePauseMilliseconds": 50,
                    },
                },
                "rootNode": "start",
                "lastChangeTimestamp": 1,
                "nodeConfigs": [
                    {
                        "nodeId": "start",
                        "ignoreError": True,
                        "functionConf": {
                            "type": "dummy",
                            "name": "dummy",
                            "timeoutMilliseconds": 1000,
                            "conf": {},
                        },
                        "routerConf": {
                            "type": "stupid_end",
                            "name": "stupid_end",
                            "conf": {},
                        },
                    }
                ],
            }
        ],
        "functionMap": {},
    },
}


class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        if length > 0:
            self.rfile.read(length)
        payload = json.dumps(CONFIG_RESPONSE).encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def log_message(self, fmt, *args):
        return


server = HTTPServer(("127.0.0.1", 0), Handler)
with open(sys.argv[1], "w") as port_file:
    port_file.write(str(server.server_address[1]))
server.serve_forever()
PY
}

start_mock_admin() {
    if [ -n "${MOCK_PID}" ] && kill -0 "${MOCK_PID}" 2>/dev/null; then
        return 0
    fi
    ensure_workdir || return 1
    write_mock_server || return 1
    : > "${WORKDIR}/mock.port"
    python3 "${WORKDIR}/mock_admin.py" "${WORKDIR}/mock.port" >"${WORKDIR}/mock.log" 2>&1 &
    MOCK_PID=$!

    local i=0
    while [ "${i}" -lt 10 ]; do
        if [ -s "${WORKDIR}/mock.port" ]; then
            MOCK_PORT="$(cat "${WORKDIR}/mock.port")"
            if [ -n "${MOCK_PORT}" ]; then
                return 0
            fi
        fi
        if ! kill -0 "${MOCK_PID}" 2>/dev/null; then
            printf 'FAIL: mock config server exited during startup\n' >&2
            cat "${WORKDIR}/mock.log" >&2
            return 1
        fi
        i=$((i + 1))
        sleep 1
    done
    printf 'FAIL: mock config server did not publish a port within 10s\n' >&2
    return 1
}

start_app() {
    if [ -n "${SERVER_PID}" ] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        return 0
    fi
    ensure_workdir || return 1
    if ! start_mock_admin; then
        return 1
    fi

    cat > "${WORKDIR}/application.properties" <<EOF
server.port=${APP_PORT}
global.conf.cache_prefix=test:
conf.dynamic.url=http://127.0.0.1:${MOCK_PORT}/config/defense/api/conf
conf.dynamic.group=default
session.redis.host=127.0.0.1
session.redis.port=6379
session.redis.password=
openai.stream.business=
openai.request.business=
trade_sec.ignore_class_name=
context.history.ignore_bizs=
execute.cache.enable=false
EOF

    API_APP_CONF_FILE="${WORKDIR}/application.properties" \
    API_LOG_CONF_FILE="/work/conf/log4j2.xml" \
    java -jar "${JAR}" \
        --spring.config.location="${WORKDIR}/application.properties" \
        --logging.config=file:/work/conf/log4j2.xml \
        >"${WORKDIR}/server.log" 2>&1 &
    SERVER_PID=$!
    return 0
}

wait_ready() {
    local tries="${1:-90}" i=0 out
    while [ "${i}" -lt "${tries}" ]; do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: safety-api process exited before becoming ready\n' >&2
            tail -n 40 "${WORKDIR}/server.log" >&2
            return 1
        fi
        if out="$(curl -fsS --connect-timeout 1 --max-time 2 "${BASE_URL}/basic/healthcheck" 2>/dev/null)"; then
            if [ "${out}" = "ok" ]; then
                return 0
            fi
        fi
        i=$((i + 1))
        sleep 1
    done
    printf 'FAIL: /basic/healthcheck did not return ok within %ss\n' "${tries}" >&2
    tail -n 40 "${WORKDIR}/server.log" >&2
    return 1
}

test_version() {
    local output rc

    if [ ! -f "${JAR}" ]; then
        printf 'FAIL: application jar not found: %s\n' "${JAR}" >&2
        return 1
    fi

    if output="$(python3 - "${JAR}" "${EXPECTED_VERSION}" <<'PY'
import sys
import zipfile

jar_path = sys.argv[1]
expected = sys.argv[2]
suffix = "META-INF/maven/com.jd.security.llmsec/safety-api/pom.properties"
try:
    with zipfile.ZipFile(jar_path) as zf:
        matches = [name for name in zf.namelist() if name.endswith(suffix)]
        if len(matches) != 1:
            print("pom.properties entries: %r" % (matches,))
            sys.exit(1)
        props = zf.read(matches[0]).decode("utf-8", "replace")
except Exception as exc:
    print("cannot read jar metadata: %s" % exc)
    sys.exit(1)

version = None
for line in props.splitlines():
    if line.startswith("version="):
        version = line.split("=", 1)[1].strip()
        break
if version != expected + "-SNAPSHOT":
    print("expected=%s actual=%r" % (expected + "-SNAPSHOT", version))
    sys.exit(1)
print(version)
PY
    )"; then
        :
    else
        rc=$?
        printf 'FAIL: safety-api artifact version check failed (rc=%s): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [ "${output}" != "${EXPECTED_VERSION}-SNAPSHOT" ]; then
        printf 'FAIL: safety-api artifact version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}-SNAPSHOT" "${output}" >&2
        return 1
    fi

    printf 'PASS: safety-api artifact version is %s (upstream Maven version for tag %s)\n' \
        "${output}" "${EXPECTED_VERSION}"
    return 0
}

test_runtime_identity() {
    local user uid content

    user="$(id -un)"
    uid="$(id -u)"
    if [ "${user}" != "joysafety" ]; then
        printf 'FAIL: expected runtime user joysafety, got <%s>\n' "${user}" >&2
        return 1
    fi
    if [ "${uid}" = "0" ]; then
        printf 'FAIL: service user must be non-root, got uid 0\n' >&2
        return 1
    fi

    PROBE_FILE="/work/logs/.joysafety-test-$$"
    if ! printf 'joysafety-write-check\n' > "${PROBE_FILE}"; then
        printf 'FAIL: /work/logs is not writable by %s\n' "${user}" >&2
        PROBE_FILE=""
        return 1
    fi
    if ! content="$(cat "${PROBE_FILE}" 2>&1)"; then
        printf 'FAIL: cannot read back probe file in /work/logs: %s\n' "${content}" >&2
        rm -f "${PROBE_FILE}"
        PROBE_FILE=""
        return 1
    fi
    rm -f "${PROBE_FILE}"
    PROBE_FILE=""
    if [ "${content}" != "joysafety-write-check" ]; then
        printf 'FAIL: /work/logs write/read mismatch: got <%s>\n' "${content}" >&2
        return 1
    fi

    printf 'PASS: runs as non-root user %s and /work/logs write/read works\n' "${user}"
    return 0
}

test_healthcheck() {
    local body rc

    if [ ! -f "${JAR}" ]; then
        printf 'FAIL: application jar not found: %s\n' "${JAR}" >&2
        return 1
    fi
    if ! start_app; then
        printf 'FAIL: could not start safety-api service\n' >&2
        return 1
    fi
    if ! wait_ready 90; then
        return 1
    fi

    if body="$(curl -fsS --connect-timeout 2 --max-time 5 "${BASE_URL}/basic/healthcheck" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: GET /basic/healthcheck failed (rc=%s): %s\n' "${rc}" "${body}" >&2
        return 1
    fi
    if [ "${body}" != "ok" ]; then
        printf 'FAIL: GET /basic/healthcheck expected <ok>, got <%s>\n' "${body}" >&2
        return 1
    fi

    printf 'PASS: safety-api is ready and /basic/healthcheck returned ok\n'
    return 0
}

test_defense_sync() {
    local payload response parsed rc

    if ! start_app; then
        printf 'FAIL: could not start safety-api service\n' >&2
        return 1
    fi
    if ! wait_ready 90; then
        return 1
    fi

    payload='{"requestId":"req-joysafety-1","timestamp":1714357130226,"plainText":"hello-safety-check","businessType":"toC","responseMode":"sync","contentType":"text","content":"hello-safety-check","messageInfo":{"fromRole":"user","fromId":"user1","toRole":"robot","toId":"robot1","ext":{}}}'

    if response="$(curl -sS --connect-timeout 2 --max-time 15 -X POST \
        -H 'Content-Type: application/json' \
        -d "${payload}" \
        "${BASE_URL}/llmsec/api/defense/v2/testapp1" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: POST /llmsec/api/defense/v2/testapp1 failed (rc=%s): %s\n' \
            "${rc}" "${response}" >&2
        return 1
    fi

    if parsed="$(printf '%s' "${response}" | python3 -c '
import json
import sys

try:
    data = json.load(sys.stdin)
except Exception as exc:
    print("invalid json: %s" % exc)
    sys.exit(1)
if data.get("code") != 0:
    print("code=%r message=%r" % (data.get("code"), data.get("message")))
    sys.exit(1)
items = data.get("data")
if not isinstance(items, list) or len(items) != 1:
    print("unexpected data: %r" % (items,))
    sys.exit(1)
item = items[0]
expected = {
    "riskCode": 0,
    "riskCheckType": "mixed",
    "riskCheckName": "dummy",
    "checkedContent": "hello-safety-check",
}
actual = {
    "riskCode": item.get("riskCode"),
    "riskCheckType": item.get("riskCheckType"),
    "riskCheckName": item.get("riskCheckName"),
    "checkedContent": item.get("checkedContent"),
}
if actual != expected:
    print("expected=%r actual=%r" % (expected, actual))
    sys.exit(1)
print("ok")
')"; then
        :
    else
        rc=$?
        printf 'FAIL: defense API response validation failed (rc=%s): %s\n' \
            "${rc}" "${parsed}" >&2
        printf 'FAIL: raw response: %s\n' \
            "$(printf '%s' "${response}" | tr '\n' ' ' | cut -c1-500)" >&2
        return 1
    fi

    printf 'PASS: sync defense request ran the configured dummy chain and returned riskCode 0 (mixed)\n'
    return 0
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_runtime_identity; then
        failures=$((failures + 1))
    fi
    if ! test_healthcheck; then
        failures=$((failures + 1))
    fi
    if ! test_defense_sync; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
