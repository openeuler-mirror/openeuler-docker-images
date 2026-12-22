#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="accelerated-container-image"
BIN_DIR="/opt/overlaybd/snapshotter"
CONVERTOR="${BIN_DIR}/convertor"
SNAPSHOTTER="${BIN_DIR}/overlaybd-snapshotter"
CTR="${BIN_DIR}/ctr"
SNAPSHOTTER_NAME="overlaybd"

WORK_ROOT=""
ROOT_DIR=""
SOCKET=""
CTR_OUTPUT=""
REG_PID=""
SNAP_PIDS=()
HELPERS_CREATED=0
HELPER_DIR_CREATED=0

cleanup() {
    if [[ -n "${REG_PID}" ]] && kill -0 "${REG_PID}" 2>/dev/null; then
        kill "${REG_PID}"
        wait "${REG_PID}"
    fi
    if (( ${#SNAP_PIDS[@]} > 0 )); then
        local pid
        for pid in "${SNAP_PIDS[@]}"; do
            if kill -0 "${pid}" 2>/dev/null; then
                kill "${pid}"
            fi
            wait "${pid}" 2>/dev/null
        done
    fi
    if (( HELPERS_CREATED == 1 )); then
        rm -f /opt/overlaybd/bin/overlaybd-create \
              /opt/overlaybd/bin/overlaybd-apply \
              /opt/overlaybd/bin/overlaybd-commit
        if (( HELPER_DIR_CREATED == 1 )); then
            rmdir /opt/overlaybd/bin 2>/dev/null
        fi
    fi
    if [[ -n "${WORK_ROOT}" ]]; then
        rm -rf "${WORK_ROOT}"
    fi
}

trap cleanup EXIT

require_binary() {
    local path="$1"
    if [[ ! -x "${path}" ]]; then
        printf 'FAIL: required binary not found or not executable: %s\n' "${path}" >&2
        return 1
    fi
}

test_version() {
    local output rc line version_line reported suffix

    require_binary "${CONVERTOR}" || return 1

    if output="$("${CONVERTOR}" --help 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: convertor --help exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    version_line=""
    while IFS= read -r line; do
        case "${line}" in
            "Version: "*)
                version_line="${line#Version: }"
                break
                ;;
        esac
    done <<< "${output}"

    if [[ -z "${version_line}" ]]; then
        printf 'FAIL: convertor --help did not report a Version line: %s\n' "${output}" >&2
        return 1
    fi

    reported="${version_line#[vV]}"
    if [[ "${reported}" != "${EXPECTED_VERSION}_"* ]]; then
        printf 'FAIL: version mismatch: expected=<%s_...> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version_line}" >&2
        return 1
    fi
    suffix="${reported#"${EXPECTED_VERSION}_"}"
    if [[ ! "${suffix}" =~ ^[0-9]{14}\.[0-9a-f]{7,}$ ]]; then
        printf 'FAIL: version build suffix mismatch: expected=<YYYYMMDDhhmmss.commit> actual=<%s>\n' \
            "${version_line}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version_line}"
}

setup_conversion_helpers() {
    local dir="/opt/overlaybd/bin"

    if [[ -x "${dir}/overlaybd-create" &&
          -x "${dir}/overlaybd-apply" &&
          -x "${dir}/overlaybd-commit" ]]; then
        return 0
    fi

    if [[ ! -e "${dir}" ]]; then
        mkdir -p "${dir}" || return 1
        HELPER_DIR_CREATED=1
    fi

    cat > "${dir}/overlaybd-create" <<'HELPER' || return 1
#!/bin/bash
set -uo pipefail
data="$1"
index="$2"
printf 'overlaybd-fixture-data\n' > "${data}" || exit 1
printf 'overlaybd-fixture-index\n' > "${index}" || exit 1
HELPER

    cat > "${dir}/overlaybd-apply" <<'HELPER' || return 1
#!/bin/bash
set -uo pipefail
layer="$1"
config="$2"
[[ -s "${layer}" ]] || exit 1
[[ -s "${config}" ]] || exit 1
grep -q 'writable_data' "${config}" || exit 1
printf 'overlaybd-fixture-applied\n' > "$(dirname "${layer}")/apply.marker" || exit 1
HELPER

    cat > "${dir}/overlaybd-commit" <<'HELPER' || return 1
#!/bin/bash
set -uo pipefail
data="$1"
index="$2"
out="$3"
[[ -s "${data}" ]] || exit 1
[[ -s "${index}" ]] || exit 1
marker="$(dirname "${out}")/apply.marker"
[[ -s "${marker}" ]] || exit 1
printf 'ZFile\x00\x01\x00tuji.yyf@Alibaba' > "${out}" || exit 1
cat "${data}" >> "${out}" || exit 1
cat "${marker}" >> "${out}" || exit 1
HELPER

    chmod 0755 "${dir}/overlaybd-create" \
               "${dir}/overlaybd-apply" \
               "${dir}/overlaybd-commit" || return 1
    HELPERS_CREATED=1
}

test_convertor_conversion() {
    local conv_root reg_port_file reg_log conv_dir conv_log port i validation

    require_binary "${CONVERTOR}" || return 1

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found; required for the local OCI registry fixture\n' >&2
        return 1
    fi

    conv_root="${WORK_ROOT}/convertor"
    mkdir -p "${conv_root}" || return 1
    reg_port_file="${conv_root}/registry.port"
    reg_log="${conv_root}/registry.log"
    conv_dir="${conv_root}/work"
    conv_log="${conv_root}/convertor.log"

    cat > "${conv_root}/registry.py" <<'PY' || return 1
import hashlib
import io
import json
import sys
import tarfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

port_file = sys.argv[1]
version = sys.argv[2]
repo = "fixture/image"

buf = io.BytesIO()
with tarfile.open(fileobj=buf, mode="w") as tf:
    data = ("overlaybd-fixture-" + version + "\n").encode()
    info = tarfile.TarInfo("fixture.txt")
    info.size = len(data)
    info.mode = 0o644
    tf.addfile(info, io.BytesIO(data))
layer_bytes = buf.getvalue()
layer_digest = "sha256:" + hashlib.sha256(layer_bytes).hexdigest()

config = {
    "architecture": "amd64",
    "os": "linux",
    "rootfs": {"type": "layers", "diff_ids": [layer_digest]},
    "config": {},
}
config_bytes = json.dumps(config, separators=(",", ":")).encode()
config_digest = "sha256:" + hashlib.sha256(config_bytes).hexdigest()

manifest = {
    "schemaVersion": 2,
    "mediaType": "application/vnd.oci.image.manifest.v1+json",
    "config": {
        "mediaType": "application/vnd.oci.image.config.v1+json",
        "digest": config_digest,
        "size": len(config_bytes),
    },
    "layers": [{
        "mediaType": "application/vnd.oci.image.layer.v1.tar",
        "digest": layer_digest,
        "size": len(layer_bytes),
    }],
}
manifest_bytes = json.dumps(manifest, separators=(",", ":")).encode()
manifest_digest = "sha256:" + hashlib.sha256(manifest_bytes).hexdigest()
blobs = {
    config_digest: (config_bytes, "application/vnd.oci.image.config.v1+json"),
    layer_digest: (layer_bytes, "application/vnd.oci.image.layer.v1.tar"),
}


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt, *args):
        sys.stderr.write("registry: " + (fmt % args) + "\n")

    def send_body(self, code, body=b"", ctype="application/json", extra=None):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Docker-Distribution-Api-Version", "registry/2.0")
        for key, value in (extra or {}).items():
            self.send_header(key, value)
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def do_HEAD(self):
        self.do_GET()

    def do_GET(self):
        path = self.path.split("?", 1)[0]
        if path in ("/v2/", "/v2"):
            self.send_body(200, b"{}")
        elif path in (
            "/v2/" + repo + "/manifests/latest",
            "/v2/" + repo + "/manifests/" + manifest_digest,
        ):
            self.send_body(
                200,
                manifest_bytes,
                "application/vnd.oci.image.manifest.v1+json",
                {"Docker-Content-Digest": manifest_digest},
            )
        elif path.startswith("/v2/" + repo + "/blobs/"):
            digest = path.rsplit("/", 1)[1]
            if digest in blobs:
                body, ctype = blobs[digest]
                self.send_body(200, body, ctype, {"Docker-Content-Digest": digest})
            else:
                self.send_body(404, b'{"errors":[{"code":"BLOB_UNKNOWN"}]}')
        else:
            self.send_body(404, b'{"errors":[{"code":"NAME_UNKNOWN"}]}')

    def do_POST(self):
        self.send_body(404, b"{}")

    def do_PUT(self):
        self.send_body(404, b"{}")

    def do_PATCH(self):
        self.send_body(404, b"{}")


server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
with open(port_file, "w", encoding="utf-8") as handle:
    handle.write(str(server.server_address[1]))
server.serve_forever()
PY

    python3 "${conv_root}/registry.py" "${reg_port_file}" "${EXPECTED_VERSION}" \
        >"${conv_root}/registry.out" 2>"${reg_log}" &
    REG_PID=$!

    for ((i = 0; i < 50; i++)); do
        if [[ -s "${reg_port_file}" ]]; then
            break
        fi
        if ! kill -0 "${REG_PID}" 2>/dev/null; then
            printf 'FAIL: local OCI registry exited before publishing a port\n' >&2
            cat "${reg_log}" >&2
            return 1
        fi
        sleep 0.1
    done

    if [[ ! -s "${reg_port_file}" ]]; then
        printf 'FAIL: local OCI registry did not publish a port\n' >&2
        cat "${reg_log}" >&2
        return 1
    fi
    port="$(cat "${reg_port_file}")" || return 1

    setup_conversion_helpers || return 1

    if "${CONVERTOR}" \
        -r "127.0.0.1:${port}/fixture/image" \
        --plain \
        -i latest \
        -o converted \
        --no-upload \
        --dump-manifest \
        --reserve \
        -d "${conv_dir}" >"${conv_log}" 2>&1; then
        :
    else
        local rc=$?
        printf 'FAIL: convertor conversion exited %s\n' "${rc}" >&2
        cat "${conv_log}" >&2
        cat "${reg_log}" >&2
        return 1
    fi

    if ! validation="$(python3 - "${conv_dir}" <<'PY' 2>&1
import hashlib
import json
import os
import sys

root = sys.argv[1]
manifest_paths = []
commit_paths = []
for dirpath, _dirnames, filenames in os.walk(root):
    for name in filenames:
        path = os.path.join(dirpath, name)
        if name == "manifest.json":
            manifest_paths.append(path)
        elif name == "overlaybd.commit":
            commit_paths.append(path)


def fail(message):
    print("FAIL: " + message)
    sys.exit(1)


if len(manifest_paths) != 1:
    fail("expected exactly one manifest.json, found %r" % (manifest_paths,))
manifest_dir = os.path.dirname(manifest_paths[0])
config_path = os.path.join(manifest_dir, "config.json")
if not os.path.isfile(config_path):
    fail("expected config.json next to manifest.json, not found at %r" % (config_path,))
if len(commit_paths) != 1:
    fail("expected exactly one overlaybd.commit, found %r" % (commit_paths,))

with open(commit_paths[0], "rb") as handle:
    commit_bytes = handle.read()
magics = (
    b"ZFile\x00\x01\x00tuji.yyf@Alibaba",
    b"LSMT\x00\x01\x02\x00e~c\xd2\x94D\x08L\xa2\xd2\xc8\xecO\xcf\xae\x8a",
)
if len(commit_bytes) < 24 or commit_bytes[:24] not in magics:
    fail("overlaybd.commit does not start with an overlaybd magic header")

commit_digest = "sha256:" + hashlib.sha256(commit_bytes).hexdigest()
commit_size = len(commit_bytes)

with open(manifest_paths[0], "r", encoding="utf-8") as handle:
    manifest = json.load(handle)
with open(config_path, "r", encoding="utf-8") as handle:
    config = json.load(handle)

if manifest.get("mediaType") != "application/vnd.docker.distribution.manifest.v2+json":
    fail("unexpected converted manifest mediaType: %r" % (manifest.get("mediaType"),))
layers = manifest.get("layers")
if not isinstance(layers, list) or len(layers) != 1:
    fail("expected one converted layer in manifest, found %r" % (layers,))
layer = layers[0]
if layer.get("digest") != commit_digest:
    fail("layer digest mismatch: manifest=%r artifact=%r" % (layer.get("digest"), commit_digest))
if layer.get("size") != commit_size:
    fail("layer size mismatch: manifest=%r artifact=%r" % (layer.get("size"), commit_size))
if layer.get("mediaType") != "application/vnd.docker.image.rootfs.diff.tar":
    fail("unexpected converted layer mediaType: %r" % (layer.get("mediaType"),))
annotations = layer.get("annotations", {})
expected_annotations = {
    "containerd.io/snapshot/overlaybd/blob-digest": commit_digest,
    "containerd.io/snapshot/overlaybd/blob-size": str(commit_size),
    "containerd.io/snapshot/overlaybd/version": "0.1.0",
}
for key, expected in expected_annotations.items():
    if annotations.get(key) != expected:
        fail("annotation %s mismatch: expected=%r actual=%r" % (key, expected, annotations.get(key)))
diff_ids = config.get("rootfs", {}).get("diff_ids")
if diff_ids != [commit_digest]:
    fail("config rootfs diff_ids mismatch: expected=%r actual=%r" % ([commit_digest], diff_ids))

print("PASS: convertor produced overlaybd manifest layer %s (%s bytes)" % (commit_digest, commit_size))
PY
)"; then
        printf 'FAIL: convertor output validation failed\n' >&2
        printf '%s\n' "${validation}" >&2
        printf '%s\n' "--- convertor log ---" >&2
        cat "${conv_log}" >&2
        return 1
    fi

    printf '%s\n' "${validation}"

    if kill -0 "${REG_PID}" 2>/dev/null; then
        kill "${REG_PID}"
    fi
    if wait "${REG_PID}" 2>/dev/null; then
        :
    fi
    REG_PID=""

    printf 'PASS: convertor conversion data path\n'
}

run_ctr() {
    local rc

    if CTR_OUTPUT="$("${CTR}" --address "${SOCKET}" snapshots \
        --snapshotter "${SNAPSHOTTER_NAME}" "$@" 2>&1)"; then
        return 0
    else
        rc=$?
        printf 'FAIL: ctr snapshots %s exited %s: %s\n' "$*" "${rc}" "${CTR_OUTPUT}" >&2
        return 1
    fi
}

start_snapshotter() {
    local base="$1" i snap_pid probe_out

    require_binary "${SNAPSHOTTER}" || return 1
    require_binary "${CTR}" || return 1

    mkdir -p "${base}" || return 1
    ROOT_DIR="${base}/root"
    SOCKET="${base}/overlaybd.sock"

    cat > "${base}/config.json" <<EOF || return 1
{
    "root": "${ROOT_DIR}",
    "address": "${SOCKET}",
    "verbose": "info",
    "rwMode": "overlayfs",
    "runtimeType": "containerd",
    "logReportCaller": false,
    "autoRemoveDev": false,
    "mirrorRegistry": []
}
EOF

    "${SNAPSHOTTER}" "${base}/config.json" \
        > "${base}/snapshotter.log" 2>&1 &
    snap_pid=$!
    SNAP_PIDS+=("${snap_pid}")

    for ((i = 0; i < 50; i++)); do
        if ! kill -0 "${snap_pid}" 2>/dev/null; then
            printf 'FAIL: overlaybd-snapshotter exited before becoming ready\n' >&2
            cat "${base}/snapshotter.log" >&2
            return 1
        fi
        if [[ -S "${SOCKET}" ]]; then
            if probe_out="$("${CTR}" --address "${SOCKET}" snapshots \
                --snapshotter "${SNAPSHOTTER_NAME}" info __overlaybd_readiness__ 2>&1)"; then
                return 0
            fi
            if [[ "${probe_out}" == *"snapshot does not exist"* ||
                  "${probe_out}" == *"not found"* ]]; then
                return 0
            fi
        fi
        sleep 0.2
    done

    printf 'FAIL: overlaybd-snapshotter did not become ready on %s\n' "${SOCKET}" >&2
    cat "${base}/snapshotter.log" >&2
    return 1
}

find_snapshot_dir() {
    local candidate snap_dir=""

    for candidate in "${ROOT_DIR}/snapshots"/*; do
        if [[ -d "${candidate}" ]]; then
            if [[ -n "${snap_dir}" ]]; then
                printf 'FAIL: expected exactly one snapshot directory under %s/snapshots\n' \
                    "${ROOT_DIR}" >&2
                return 1
            fi
            snap_dir="${candidate}"
        fi
    done
    if [[ -z "${snap_dir}" || ! -d "${snap_dir}/fs" ]]; then
        printf 'FAIL: prepared snapshot filesystem directory not found under %s/snapshots\n' \
            "${ROOT_DIR}" >&2
        return 1
    fi
    printf '%s' "${snap_dir}"
}

test_snapshotter_normal_path() {
    local snap_dir payload read_back

    start_snapshotter "${WORK_ROOT}/snapshotter-normal" || return 1

    if ! run_ctr prepare active-base; then
        return 1
    fi

    snap_dir="$(find_snapshot_dir)" || return 1

    payload="overlaybd-probe-${EXPECTED_VERSION}"
    printf '%s\n' "${payload}" > "${snap_dir}/fs/probe.txt" || return 1
    read_back="$(cat "${snap_dir}/fs/probe.txt")" || return 1
    if [[ "${read_back}" != "${payload}" ]]; then
        printf 'FAIL: snapshot fs write/read mismatch: expected=<%s> actual=<%s>\n' \
            "${payload}" "${read_back}" >&2
        return 1
    fi

    if ! run_ctr commit committed-base active-base; then
        return 1
    fi

    if ! run_ctr info committed-base; then
        return 1
    fi
    if ! grep -Eq '"Kind"[[:space:]]*:[[:space:]]*"Committed"' <<< "${CTR_OUTPUT}" ||
       ! grep -Eq '"Name"[[:space:]]*:[[:space:]]*"committed-base"' <<< "${CTR_OUTPUT}"; then
        printf 'FAIL: committed snapshot info mismatch: %s\n' "${CTR_OUTPUT}" >&2
        return 1
    fi

    read_back="$(cat "${snap_dir}/fs/probe.txt")" || return 1
    if [[ "${read_back}" != "${payload}" ]]; then
        printf 'FAIL: snapshot data lost after commit: expected=<%s> actual=<%s>\n' \
            "${payload}" "${read_back}" >&2
        return 1
    fi

    if ! run_ctr prepare active-child committed-base; then
        return 1
    fi

    if ! run_ctr info active-child; then
        return 1
    fi
    if ! grep -Eq '"Kind"[[:space:]]*:[[:space:]]*"Active"' <<< "${CTR_OUTPUT}" ||
       ! grep -Eq '"Parent"[[:space:]]*:[[:space:]]*"committed-base"' <<< "${CTR_OUTPUT}"; then
        printf 'FAIL: child snapshot info mismatch: %s\n' "${CTR_OUTPUT}" >&2
        return 1
    fi

    if ! run_ctr ls; then
        return 1
    fi
    if ! grep -Eq '^active-child[[:space:]]+committed-base[[:space:]]+Active' <<< "${CTR_OUTPUT}" ||
       ! grep -Eq '^committed-base[[:space:]]+Committed' <<< "${CTR_OUTPUT}"; then
        printf 'FAIL: snapshot list missing expected entries: %s\n' "${CTR_OUTPUT}" >&2
        return 1
    fi

    printf 'PASS: snapshotter prepare/commit/child data path\n'
}

test_snapshotter_overlaybd_path() {
    local snap_dir payload read_back conf_path

    start_snapshotter "${WORK_ROOT}/snapshotter-overlaybd" || return 1

    if ! run_ctr prepare active-overlaybd; then
        return 1
    fi

    snap_dir="$(find_snapshot_dir)" || return 1

    printf 'ZFile\x00\x01\x00tuji.yyf@Alibaba' > "${snap_dir}/fs/overlaybd.commit" || return 1
    payload="overlaybd-payload-${EXPECTED_VERSION}"
    printf '%s\n' "${payload}" > "${snap_dir}/fs/payload.txt" || return 1

    if ! run_ctr commit committed-overlaybd active-overlaybd; then
        return 1
    fi

    if ! run_ctr info committed-overlaybd; then
        return 1
    fi
    if ! grep -Eq '"Kind"[[:space:]]*:[[:space:]]*"Committed"' <<< "${CTR_OUTPUT}" ||
       ! grep -Eq '"Name"[[:space:]]*:[[:space:]]*"committed-overlaybd"' <<< "${CTR_OUTPUT}" ||
       ! grep -Eq '"containerd\.io/snapshot/overlaybd\.localcommitpath"[[:space:]]*:[[:space:]]*"[^"]*overlaybd\.sealed"' <<< "${CTR_OUTPUT}"; then
        printf 'FAIL: committed overlaybd snapshot info mismatch: %s\n' "${CTR_OUTPUT}" >&2
        return 1
    fi

    conf_path="${snap_dir}/block/config.v1.json"
    if [[ ! -s "${conf_path}" ]]; then
        printf 'FAIL: overlaybd backstore config not created: %s\n' "${conf_path}" >&2
        return 1
    fi
    if ! python3 - "${conf_path}" "${snap_dir}/fs" <<'PY'
import json
import sys

with open(sys.argv[1], "r", encoding="utf-8") as handle:
    config = json.load(handle)
lowers = config.get("lowers", [])
if not any(lower.get("dir") == sys.argv[2] for lower in lowers):
    print("FAIL: overlaybd backstore lowers missing dir %s: %r" % (sys.argv[2], lowers))
    sys.exit(1)
PY
    then
        printf 'FAIL: overlaybd backstore config mismatch: %s\n' "$(cat "${conf_path}")" >&2
        return 1
    fi

    read_back="$(cat "${snap_dir}/fs/payload.txt")" || return 1
    if [[ "${read_back}" != "${payload}" ]]; then
        printf 'FAIL: overlaybd snapshot data missing after commit: expected=<%s> actual=<%s>\n' \
            "${payload}" "${read_back}" >&2
        return 1
    fi

    printf 'PASS: snapshotter overlaybd local-block data path\n'
}

main() {
    local failures=0

    WORK_ROOT="$(mktemp -d)" || return 1

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_convertor_conversion; then
        failures=$((failures + 1))
    fi
    if ! test_snapshotter_normal_path; then
        failures=$((failures + 1))
    fi
    if ! test_snapshotter_overlaybd_path; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
