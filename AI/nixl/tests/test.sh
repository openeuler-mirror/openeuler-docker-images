#!/bin/bash
set -u

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_version() {
    local output rc expected

    if output=$(python3 - 2>&1 <<'PY'
from importlib.metadata import version

print(version("nixl"))
print(version("nixl-cu12"))
PY
    ); then
        :
    else
        rc=$?
        printf 'FAIL: version query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected="${EXPECTED_VERSION}"$'\n'"${EXPECTED_VERSION}"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${EXPECTED_VERSION}"
}

test_core_transfer() {
    local output rc

    if output=$(python3 - 2>&1 <<'PY'
import time

import numpy as np
from nixl import nixl_agent, nixl_agent_config

size = 4096
src = np.arange(size, dtype=np.uint8)
dst = np.zeros(size, dtype=np.uint8)

initiator = nixl_agent(
    "test_initiator", nixl_agent_config(backends=["UCX"])
)
target = nixl_agent(
    "test_target", nixl_agent_config(backends=["UCX"])
)

assert "UCX" in initiator.get_plugin_list(), initiator.get_plugin_list()
assert "UCX" in target.get_plugin_list(), target.get_plugin_list()

initiator_reg = None
target_reg = None
handle = None
remote_added = False

try:
    initiator_reg = initiator.register_memory(
        [(src.ctypes.data, src.nbytes, 0, "")], mem_type="DRAM"
    )
    target_reg = target.register_memory(
        [(dst.ctypes.data, dst.nbytes, 0, "")], mem_type="DRAM"
    )
    assert initiator_reg is not None
    assert target_reg is not None

    loaded_name = initiator.add_remote_agent(target.get_agent_metadata())
    remote_added = True
    if isinstance(loaded_name, bytes):
        loaded_name = loaded_name.decode("utf-8")
    assert loaded_name == target.name, loaded_name

    local_descs = initiator.get_xfer_descs(
        [(src.ctypes.data, src.nbytes, 0)], mem_type="DRAM"
    )
    remote_descs = initiator.get_xfer_descs(
        [(dst.ctypes.data, dst.nbytes, 0)], mem_type="DRAM"
    )
    assert local_descs is not None
    assert remote_descs is not None

    handle = initiator.initialize_xfer(
        "WRITE", local_descs, remote_descs, target.name
    )
    state = initiator.transfer(handle)
    deadline = time.monotonic() + 15.0
    while state == "PROC" and time.monotonic() < deadline:
        time.sleep(0.01)
        state = initiator.check_xfer_state(handle)

    assert state == "DONE", f"unexpected transfer state: {state}"
    assert np.array_equal(dst, src), "transferred data does not match source"
finally:
    if handle is not None:
        initiator.release_xfer_handle(handle)
    if remote_added:
        initiator.remove_remote_agent(target.name)
    if initiator_reg is not None:
        initiator.deregister_memory(initiator_reg)
    if target_reg is not None:
        target.deregister_memory(target_reg)
PY
    ); then
        :
    else
        rc=$?
        printf 'FAIL: core NIXL transfer exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    printf 'PASS: core transfer\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_transfer; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
