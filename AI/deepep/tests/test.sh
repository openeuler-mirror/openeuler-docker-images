#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON="python3"

test_version() {
    local output rc

    if ! command -v "${PYTHON}" >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in runtime image\n' >&2
        return 1
    fi

    if output="$("${PYTHON}" -c '
import importlib.metadata
import deep_ep
print(importlib.metadata.version("deep_ep"))
' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: deep_ep import/version command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: deep_ep version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: deep_ep package version is %s\n' "${output}"
}

test_extension_import() {
    local output rc

    if output="$("${PYTHON}" -c '
import deep_ep
import deep_ep_cpp
assert hasattr(deep_ep, "Buffer"), "Buffer missing from deep_ep"
assert hasattr(deep_ep, "EventOverlap"), "EventOverlap missing from deep_ep"
assert hasattr(deep_ep_cpp, "Config"), "Config missing from deep_ep_cpp"
assert hasattr(deep_ep_cpp, "get_low_latency_rdma_size_hint"), "size hint missing"
print("ok")
' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: deep_ep extension import failed (exit %s): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "ok" ]]; then
        printf 'FAIL: unexpected import check output: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: deep_ep and deep_ep_cpp extension import with expected API\n'
}

test_config_semantics() {
    local output rc

    if output="$("${PYTHON}" -c '
from deep_ep import Buffer, Config

Buffer.set_num_sms(24)
assert Buffer.num_sms == 24, Buffer.num_sms

dispatch = Buffer.get_dispatch_config(8)
combine = Buffer.get_combine_config(8)
assert dispatch.get_rdma_buffer_size_hint(64, 8) == 0
assert combine.get_rdma_buffer_size_hint(64, 8) == 0

nvl_small = dispatch.get_nvl_buffer_size_hint(64, 8)
nvl_large = dispatch.get_nvl_buffer_size_hint(128, 8)
assert nvl_small > 0 and nvl_small % 128 == 0, nvl_small
assert nvl_large > nvl_small and nvl_large % 128 == 0, nvl_large

try:
    Config(20, 6, 256, 128, 128)
except Exception:
    pass
else:
    raise AssertionError("invalid Config with send>=recv was accepted")

try:
    Buffer.set_num_sms(23)
except AssertionError:
    pass
else:
    raise AssertionError("odd SM count was accepted")

Buffer.set_num_sms(20)
print("ok")
' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: deep_ep Config semantics check exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "ok" ]]; then
        printf 'FAIL: unexpected Config check output: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: Config validation and buffer size hints follow DeepEP contract\n'
}

test_low_latency_size_hint() {
    local output rc

    if output="$("${PYTHON}" -c '
from deep_ep import Buffer

hint_small = Buffer.get_low_latency_rdma_size_hint(128, 1024, 8, 32)
hint_large = Buffer.get_low_latency_rdma_size_hint(128, 7168, 8, 256)
assert hint_small == 34079104, hint_small
assert hint_large == 1908410496, hint_large
assert hint_large > hint_small
print("ok")
' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: low-latency size hint check exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "ok" ]]; then
        printf 'FAIL: unexpected size hint output: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: low-latency RDMA buffer size hints match upstream layout\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_extension_import; then
        failures=$((failures + 1))
    fi
    if ! test_config_semantics; then
        failures=$((failures + 1))
    fi
    if ! test_low_latency_size_hint; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
