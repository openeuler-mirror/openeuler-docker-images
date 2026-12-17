#!/bin/bash
# Functional test for the lmcache-ascend image.
#
# Validates the installed LMCache-Ascend package version, the compiled
# Ascend native extensions and their registration with LMCache's NPU device
# backend, CPU-accessible LMCache-Ascend plugin logic (KV cache format
# detection and hole lookup derivation), and the LMCache TCP cache protocol
# served by lmcache_server using the CPU storage backend (HEALTH, PUT, EXIST,
# GET write-then-read).

set -u
set -o pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON="python3"
SERVER_BIN="lmcache_server"
SERVER_PID=""
WORK_DIR=""

cleanup() {
    if [[ -n "${SERVER_PID}" ]]; then
        if kill -0 "${SERVER_PID}" 2>/dev/null; then
            kill "${SERVER_PID}" 2>/dev/null || true
            wait "${SERVER_PID}" 2>/dev/null || true
        fi
    fi
    if [[ -n "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}" || true
    fi
    return 0
}

trap cleanup EXIT

show_server_log() {
    local server_log="$1"
    local line_count=0
    if [[ -s "${server_log}" ]]; then
        printf '%s\n' '--- lmcache_server log ---' >&2
        while IFS= read -r line; do
            printf '%s\n' "${line}" >&2
            line_count=$((line_count + 1))
            if (( line_count >= 120 )); then
                printf '%s\n' '--- lmcache_server log truncated ---' >&2
                break
            fi
        done < "${server_log}"
    fi
}

test_version() {
    local output rc

    if output="$("${PYTHON}" -c \
        'import importlib.metadata as m; print(m.version("lmcache-ascend"))' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: lmcache-ascend metadata version command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: lmcache-ascend metadata version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    if output="$("${PYTHON}" -c \
        'import lmcache_ascend; print(lmcache_ascend.__version__)' 2>/dev/null)"; then
        :
    else
        rc=$?
        printf 'FAIL: import lmcache_ascend failed (exit %s)\n' "${rc}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: lmcache_ascend.__version__ mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    if output="$("${PYTHON}" - <<'PY' 2>/dev/null
import importlib.metadata as metadata
import lmcache_ascend

expected = lmcache_ascend.LMCACHE_UPSTREAM_TAG.lstrip("v")
actual = metadata.version("lmcache")
if actual != expected:
    raise SystemExit(
        f"lmcache dependency mismatch: expected={expected} actual={actual}"
    )
print(actual)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: lmcache dependency version check exited %s\n' "${rc}" >&2
        return 1
    fi

    printf 'PASS: exact version %s with paired lmcache %s\n' \
        "${EXPECTED_VERSION}" "${output}"
}

test_plugin_kv_format() {
    local output rc

    if output="$("${PYTHON}" - <<'PY' 2>&1
import lmcache_ascend
import torch
from lmcache_ascend.v1.kv_format import KVCacheFormat

merged = KVCacheFormat.detect([torch.zeros(2, 4, 16, 2, 8)])
assert merged == KVCacheFormat.MERGED_KV, merged
assert merged.get_kv_size() == 1, merged.get_kv_size()

separate = KVCacheFormat.detect(
    [(torch.zeros(4, 16, 2, 8), torch.zeros(4, 16, 2, 8))]
)
assert separate == KVCacheFormat.SEPARATE_KV, separate
assert separate.get_kv_size() == 2, separate.get_kv_size()
assert separate.is_tuple_format(), separate

mla = KVCacheFormat.detect(
    [(torch.zeros(4, 16, 1, 64), torch.zeros(4, 16, 1, 32))]
)
assert mla == KVCacheFormat.MLA_KV, mla
assert mla.get_kv_size() == 2, mla.get_kv_size()

dsa = KVCacheFormat.detect(
    [
        (
            torch.zeros(4, 16, 1, 64),
            torch.zeros(4, 16, 1, 32),
            torch.zeros(4, 16, 1, 128),
        )
    ]
)
assert dsa == KVCacheFormat.DSA_KV, dsa
assert dsa.get_kv_size() == 3, dsa.get_kv_size()

assert KVCacheFormat.detect([]) == KVCacheFormat.UNDEFINED
print("KV_FORMAT_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: plugin KV format check exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"KV_FORMAT_OK"* ]]; then
        printf 'FAIL: plugin KV format check did not report success: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: lmcache_ascend KV cache format detection\n'
}

test_plugin_hole_lookup() {
    local output rc

    if output="$("${PYTHON}" - <<'PY' 2>&1
import lmcache_ascend
from lmcache_ascend.v1.hole_segment_utils import derive_lookup_result

ranges = [(0, 10), (10, 20), (20, 30)]
hole = derive_lookup_result(
    ranges, [True, False, True], location="LocalCPUBackend"
)
assert hole.mode == "hole", hole.mode
assert hole.covered_tokens == 30, hole.covered_tokens
assert hole.tail_start == 30, hole.tail_start
assert hole.hit_ranges == [(0, 10), (20, 30)], hole.hit_ranges
assert hole.prefix_miss_ranges == [(10, 20)], hole.prefix_miss_ranges

pure = derive_lookup_result([(0, 10), (10, 20)], [True, True])
assert pure.mode == "pure_hit", pure.mode
assert pure.covered_tokens == 20, pure.covered_tokens
assert pure.prefix_miss_ranges == [], pure.prefix_miss_ranges

legacy = derive_lookup_result([(0, 10), (10, 20)], [False, True])
assert legacy.mode == "legacy", legacy.mode
assert legacy.covered_tokens == 0, legacy.covered_tokens

print("HOLE_LOOKUP_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: plugin hole lookup check exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"HOLE_LOOKUP_OK"* ]]; then
        printf 'FAIL: plugin hole lookup check did not report success: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: lmcache_ascend hole lookup derivation\n'
}

test_ascend_native_extension() {
    local output rc

    if output="$("${PYTHON}" - <<'PY' 2>/dev/null
import pathlib
import subprocess

import torch
import torch_npu  # noqa: F401
import lmcache_ascend

package_dir = pathlib.Path(lmcache_ascend.__file__).resolve().parent

c_ops_files = sorted(package_dir.glob("c_ops*.so"))
assert len(c_ops_files) == 1, c_ops_files
c_ops_path = c_ops_files[0]
assert c_ops_path.suffix == ".so", c_ops_path

kernels_so = package_dir / "libcache_kernels.so"
assert kernels_so.is_file() and kernels_so.stat().st_size > 0, kernels_so

data = c_ops_path.read_bytes()
assert b"PyInit_c_ops" in data, "PyInit_c_ops missing"
required_ops = (
    "PageBufferShapeDesc",
    "multi_layer_block_kv_transfer",
    "single_layer_kv_transfer",
    "multi_layer_kv_transfer",
    "encode_fast_new",
    "decode_fast_new",
    "pac_encode",
    "pac_decode",
    "rotary_embedding_k_fused",
    "alloc_pinned_ptr",
    "free_pinned_ptr",
    "get_gpu_pci_bus_id",
    "record_event_on_stream",
    "drain_recorded_events",
    "TransferDirection",
    "EngineKVFormat",
)
missing = [name for name in required_ops if name.encode() not in data]
assert not missing, missing

dynamic = subprocess.run(
    ["readelf", "-d", str(c_ops_path)],
    check=True,
    capture_output=True,
    text=True,
).stdout
assert "libcache_kernels.so" in dynamic, dynamic
assert "libtorch_npu.so" in dynamic, dynamic

hccl_so_files = sorted(package_dir.glob("hccl_npu_comms*.so"))
assert hccl_so_files, sorted(path.name for path in package_dir.iterdir())
import lmcache_ascend.hccl_npu_comms as hccl
assert hasattr(hccl, "HcclAgent")
assert hasattr(hccl, "ServerMeta")
assert hasattr(hccl, "ClientMeta")

hixl_so_files = sorted(package_dir.glob("hixl_npu_comms*.so"))
assert hixl_so_files, sorted(path.name for path in package_dir.iterdir())
import lmcache_ascend.hixl_npu_comms as hixl
assert hasattr(hixl, "Hixl")
assert hasattr(hixl, "MemDesc")

print("ASCEND_NATIVE_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: Ascend native extension check exited %s\n' "${rc}" >&2
        return 1
    fi

    if [[ "${output}" != *"ASCEND_NATIVE_OK"* ]]; then
        printf 'FAIL: Ascend native extension check did not report success: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: lmcache_ascend compiled native extensions and NPU ops binding\n'
}

test_protocol_roundtrip() {
    local port output rc
    local server_log

    if ! command -v "${SERVER_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: server binary not found: %s\n' "${SERVER_BIN}" >&2
        return 1
    fi

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: could not create temporary work directory\n' >&2
        return 1
    fi
    server_log="${WORK_DIR}/lmcache_server.log"

    local attempt server_ready=0
    for attempt in 1 2 3 4 5; do
        if port="$("${PYTHON}" - <<'PY' 2>&1
import socket
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.bind(("127.0.0.1", 0))
print(s.getsockname()[1])
s.close()
PY
)"; then
            :
        else
            rc=$?
            printf 'FAIL: could not allocate local port (exit %s): %s\n' \
                "${rc}" "${port}" >&2
            return 1
        fi

        if [[ ! "${port}" =~ ^[0-9]+$ ]]; then
            printf 'FAIL: allocated port is not numeric: %s\n' "${port}" >&2
            return 1
        fi

        : > "${server_log}"
        "${SERVER_BIN}" 127.0.0.1 "${port}" cpu >"${server_log}" 2>&1 &
        SERVER_PID=$!

        if output="$("${PYTHON}" - "${port}" "${SERVER_PID}" <<'PY' 2>&1
import os
import socket
import sys
import time

port = int(sys.argv[1])
pid = int(sys.argv[2])
deadline = time.monotonic() + 60.0
last_error = None
while time.monotonic() < deadline:
    try:
        with open(f"/proc/{pid}/stat") as stat_file:
            state = stat_file.read().rsplit(")", 1)[1].split()[0]
        if state == "Z":
            raise SystemExit("server process exited before accepting connections")
    except FileNotFoundError:
        raise SystemExit("server process exited before accepting connections")
    try:
        os.kill(pid, 0)
    except OSError:
        raise SystemExit("server process exited before accepting connections")
    try:
        with socket.create_connection(("127.0.0.1", port), timeout=1.0):
            raise SystemExit(0)
    except OSError as exc:
        last_error = exc
        time.sleep(0.5)
raise SystemExit(f"timed out waiting for server: {last_error}")
PY
)"; then
            server_ready=1
            break
        fi

        if [[ "${output}" == *"timed out waiting for server"* ]]; then
            if kill -0 "${SERVER_PID}" 2>/dev/null; then
                kill "${SERVER_PID}" 2>/dev/null || true
                wait "${SERVER_PID}" 2>/dev/null || true
                SERVER_PID=""
            fi
            printf 'FAIL: lmcache_server did not become ready: %s\n' "${output}" >&2
            show_server_log "${server_log}"
            return 1
        fi

        if kill -0 "${SERVER_PID}" 2>/dev/null; then
            kill "${SERVER_PID}" 2>/dev/null || true
        fi
        wait "${SERVER_PID}" 2>/dev/null || true
        SERVER_PID=""
        printf 'WARN: lmcache_server exited before readiness on port %s (attempt %s/5): %s\n' \
            "${port}" "${attempt}" "${output}" >&2
    done

    if [[ "${server_ready}" -ne 1 ]]; then
        printf 'FAIL: lmcache_server failed to start after 5 attempts\n' >&2
        show_server_log "${server_log}"
        return 1
    fi

    if output="$("${PYTHON}" - "${port}" <<'PY' 2>&1
import socket
import sys

import torch
from lmcache.utils import CacheEngineKey
from lmcache.v1.memory_management import MemoryFormat
from lmcache.v1.protocol import (
    ClientCommand,
    ClientMetaMessage,
    ServerMetaMessage,
    ServerReturnCode,
)

port = int(sys.argv[1])
payload = b"lmcache-ascend-functional-payload-0123456789"
shape = torch.Size((len(payload), 0, 0, 0))
key = CacheEngineKey(
    model_name="lmcache-test",
    world_size=1,
    worker_id=0,
    chunk_hash=0x1234ABCD,
    dtype=torch.uint8,
)


def recv_exact(sock, n):
    data = bytearray()
    while len(data) < n:
        chunk = sock.recv(n - len(data))
        if not chunk:
            raise RuntimeError("connection closed before expected bytes")
        data.extend(chunk)
    return bytes(data)


def send_command(sock, command, length=0, fmt=MemoryFormat.UNDEFINED,
                 dtype=None, tensor_shape=torch.Size((0,))):
    sock.sendall(
        ClientMetaMessage(
            command, key, length, fmt, dtype, tensor_shape
        ).serialize()
    )


def recv_meta(sock):
    header = recv_exact(sock, ServerMetaMessage.packlength())
    return ServerMetaMessage.deserialize(header)


with socket.create_connection(("127.0.0.1", port), timeout=10.0) as sock:
    sock.settimeout(10.0)

    send_command(sock, ClientCommand.HEALTH)
    response = recv_meta(sock)
    assert response.code == ServerReturnCode.SUCCESS, response

    send_command(sock, ClientCommand.EXIST)
    response = recv_meta(sock)
    assert response.code == ServerReturnCode.FAIL, response

    send_command(
        sock,
        ClientCommand.PUT,
        length=len(payload),
        fmt=MemoryFormat.BINARY,
        dtype=torch.uint8,
        tensor_shape=shape,
    )
    sock.sendall(payload)

    send_command(sock, ClientCommand.EXIST)
    response = recv_meta(sock)
    assert response.code == ServerReturnCode.SUCCESS, response

    send_command(sock, ClientCommand.GET)
    response = recv_meta(sock)
    assert response.code == ServerReturnCode.SUCCESS, response
    assert response.length == len(payload), response
    assert response.fmt == MemoryFormat.BINARY, response
    assert response.dtype == torch.uint8, response
    assert response.shape == shape, (response.shape, shape)
    received = recv_exact(sock, response.length)
    assert received == payload, (received, payload)

print("PROTOCOL_ROUNDTRIP_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: lmcache_server protocol round-trip exited %s: %s\n' \
            "${rc}" "${output}" >&2
        show_server_log "${server_log}"
        return 1
    fi

    if [[ "${output}" != *"PROTOCOL_ROUNDTRIP_OK"* ]]; then
        printf 'FAIL: protocol round-trip did not report success: %s\n' \
            "${output}" >&2
        show_server_log "${server_log}"
        return 1
    fi

    printf 'PASS: lmcache_server HEALTH/PUT/EXIST/GET round-trip\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_plugin_kv_format; then
        failures=$((failures + 1))
    fi
    if ! test_plugin_hole_lookup; then
        failures=$((failures + 1))
    fi
    if ! test_ascend_native_extension; then
        failures=$((failures + 1))
    fi
    if ! test_protocol_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
