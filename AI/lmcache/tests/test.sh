#!/bin/bash
# KunpengTest functional test for lmcache (package metadata, native Bitmap,
# TTLLock and native filesystem L2 connector round-trip).
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# The image targets Ascend NPU, but CI containers have no NPU device/driver, so
# torch_npu auto-loading fails at import time. The Dockerfile itself disables
# auto-loading with TORCH_DEVICE_BACKEND_AUTOLOAD=0 for CPU-only execution; the
# same setting is used here so the CPU/native code paths can be exercised.
# EXPECTED_VERSION is a version directory name such as
# 0.5.9-torch_npu2.9.0-cann9.1.0-python3.12; the installed lmcache package
# version must equal its leading version component.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="lmcache"
EXPECTED_PKG_VERSION="${EXPECTED_VERSION%%-*}"
export TORCH_DEVICE_BACKEND_AUTOLOAD=0
export LMCACHE_DISABLE_BANNER=1
WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

one_line() {
    printf '%s' "$1" | tr '\n' ' ' | tr -s ' ' | cut -c1-300
}

test_package_version() {
    local ver
    ver="$(python3 -c "from importlib.metadata import version; print(version('lmcache'))" 2>&1 || true)"
    if [ "${ver}" = "${EXPECTED_PKG_VERSION}" ]; then
        printf 'PASS: %s package metadata version %s matches %s\n' \
            "${APP_NAME}" "${ver}" "${EXPECTED_PKG_VERSION}"
        return 0
    fi
    printf 'FAIL: expected %s package version %s, got: %s\n' \
        "${APP_NAME}" "${EXPECTED_PKG_VERSION}" "$(one_line "${ver}")"
    return 1
}

test_native_bitmap() {
    local out rc
    out="$(python3 - <<'PY' 2>&1
from lmcache.lmcache_native import Bitmap

b = Bitmap(10)
for i in range(0, 10, 2):
    b.set(i)
assert b.popcount() == 5
assert b.get_indices_list() == [0, 2, 4, 6, 8]
assert str(b) == "1010101010"
for i in range(10):
    assert b.test(i) == (i % 2 == 0)
assert b.gather([0, 1, 2, 3, 4, 5, 6, 7, 8, 9]) == [0, 2, 4, 6, 8]

b.clear(2)
assert not b.test(2)
assert b.popcount() == 4

prefix = Bitmap(10, 3)
assert prefix.popcount() == 3
assert prefix.count_leading_ones() == 3
assert prefix.get_indices_list() == [0, 1, 2]

a = Bitmap(8)
c = Bitmap(8)
a.set_range(0, 4)
c.set_range(2, 6)
assert (a & c).get_indices_list() == [2, 3]
assert (a | c).get_indices_list() == [0, 1, 2, 3, 4, 5]
assert (~a).get_indices_list() == [4, 5, 6, 7]
print("BITMAP_OK")
PY
)"
    rc=$?
    if [ "${rc}" -eq 0 ] && printf '%s\n' "${out}" | grep -qx 'BITMAP_OK'; then
        printf 'PASS: lmcache_native Bitmap set/clear/gather/prefix/bitwise operations\n'
        return 0
    fi
    printf 'FAIL: lmcache_native Bitmap check failed (rc=%s): %s\n' "${rc}" "$(one_line "${out}")"
    return 1
}

test_native_ttl_lock() {
    local out rc
    out="$(python3 - <<'PY' 2>&1
import time
from lmcache.lmcache_native import TTLLock

lock = TTLLock()
assert not lock.is_locked()
lock.lock()
lock.lock()
assert lock.is_locked()
lock.unlock()
assert lock.is_locked()
lock.unlock()
assert not lock.is_locked()
lock.unlock()
assert not lock.is_locked()

lock.lock()
lock.reset()
assert not lock.is_locked()

ttl_lock = TTLLock(ttl_second=1)
ttl_lock.lock()
assert ttl_lock.is_locked()
time.sleep(1.2)
assert not ttl_lock.is_locked()
print("TTL_LOCK_OK")
PY
)"
    rc=$?
    if [ "${rc}" -eq 0 ] && printf '%s\n' "${out}" | grep -qx 'TTL_LOCK_OK'; then
        printf 'PASS: lmcache_native TTLLock counter, reset and TTL expiry semantics\n'
        return 0
    fi
    printf 'FAIL: lmcache_native TTLLock check failed (rc=%s): %s\n' "${rc}" "$(one_line "${out}")"
    return 1
}

test_native_fs_roundtrip() {
    local out rc
    WORKDIR="$(mktemp -d)"
    if [ -z "${WORKDIR}" ] || [ ! -d "${WORKDIR}" ]; then
        printf 'FAIL: could not create temporary directory for filesystem round-trip\n'
        return 1
    fi
    out="$(python3 - "${WORKDIR}" <<'PY' 2>&1
import select
import sys
import time

from lmcache.lmcache_fs import LMCacheFSClient
from lmcache.v1.distributed.api import ObjectKey
from lmcache.v1.distributed.key_codec import encode_storage_key

base = sys.argv[1]
client = LMCacheFSClient(base, 2, "", False, 0, 4, 0)


def wait(client, future_id, timeout=5.0):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        for fid, ok, err, per_key in client.drain_completions():
            if int(fid) == future_id:
                return ok, err, per_key
        select.select([client.event_fd()], [], [], 0.05)
    raise RuntimeError("timed out waiting for native fs completion")


try:
    key = encode_storage_key(
        ObjectKey(
            chunk_hash=ObjectKey.IntHash2Bytes(1234),
            model_name="ci_model",
            kv_rank=0,
        )
    )
    payload = bytes((i * 13) % 251 for i in range(4096))

    fid = client.submit_batch_exists([key])
    ok, err, bits = wait(client, fid)
    assert ok, err
    assert bits == [False]

    src = bytearray(payload)
    fid = client.submit_batch_set([key], [memoryview(src)])
    ok, err, _ = wait(client, fid)
    assert ok, err

    fid = client.submit_batch_exists([key])
    ok, err, bits = wait(client, fid)
    assert ok, err
    assert bits == [True]

    dst = bytearray(len(payload))
    fid = client.submit_batch_get([key], [memoryview(dst)])
    ok, err, bits = wait(client, fid)
    assert ok, err
    assert bits == [True]
    assert bytes(dst) == payload
finally:
    client.close()
print("FS_ROUNDTRIP_OK")
PY
)"
    rc=$?
    if [ "${rc}" -eq 0 ] && printf '%s\n' "${out}" | grep -qx 'FS_ROUNDTRIP_OK'; then
        printf 'PASS: native filesystem L2 client exists/set/get round-trip matches payload\n'
        return 0
    fi
    printf 'FAIL: native filesystem L2 client round-trip failed (rc=%s): %s\n' \
        "${rc}" "$(one_line "${out}")"
    return 1
}

main() {
    local failures=0
    test_package_version     || failures=$((failures + 1))
    test_native_bitmap       || failures=$((failures + 1))
    test_native_ttl_lock     || failures=$((failures + 1))
    test_native_fs_roundtrip || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
