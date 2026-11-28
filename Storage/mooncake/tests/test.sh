#!/bin/bash
# KunpengTest functional test for mooncake npu-v0.3.14.post1 (wheel install).
#
# This image installs the Ascend NPU release wheel
# `mooncake-transfer-engine-npu` (a single manylinux wheel that bundles the
# transfer-engine / store native components for Ascend NPU). The bundled
# native binaries (transfer_engine_bench, mooncake_client, ...) are linked
# against the Ascend CANN runtime (libascendcl.so), which is only present on
# NPU-equipped hosts, so this test validates the wheel WITHOUT executing the
# CANN-linked binaries: distribution version, the installed console-script
# surface, the bundled native binary and package importability.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

find_bin() {
    local name="$1" p
    command -v "${name}" 2>/dev/null && return 0
    for p in /usr/local/bin/${name} /usr/bin/${name} /bin/${name}; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_version() {
    local actual
    actual="$(python3 -c 'from importlib.metadata import version; print(version("mooncake-transfer-engine-npu"))' 2>/dev/null || true)"
    if [ "${actual}" = "${EXPECTED_VERSION#npu-v}" ]; then
        printf 'PASS: mooncake-transfer-engine-npu wheel version %s\n' "${actual}"
        return 0
    fi
    printf "FAIL: expected version '%s', got '%s'\n" "${EXPECTED_VERSION#npu-v}" "${actual}"
    return 1
}

test_tools_present() {
    local tool
    for tool in transfer_engine_bench mooncake_client mooncake_master; do
        if ! find_bin "${tool}" >/dev/null 2>&1; then
            printf 'FAIL: required tool %s not found\n' "${tool}"
            return 1
        fi
    done
    printf 'PASS: transfer_engine_bench, mooncake_client and mooncake_master console scripts are installed\n'
    return 0
}

test_native_binary_bundled() {
    local path
    path="$(python3 -c 'from mooncake._launcher import locate; print(locate("transfer_engine_bench"))' 2>/dev/null || true)"
    if [ -n "${path}" ] && [ -f "${path}" ]; then
        printf 'PASS: transfer_engine_bench native binary is bundled (%s)\n' "${path}"
        return 0
    fi
    printf 'FAIL: transfer_engine_bench native binary not bundled\n'
    return 1
}

test_package_import() {
    local out
    out="$(python3 -c 'import mooncake; print(" ".join(sorted(mooncake.__all__)))' 2>/dev/null || true)"
    if [ "${out}" = "BufferPool RegisteredBufferPool" ]; then
        printf 'PASS: mooncake Python package imports with expected public symbols\n'
        return 0
    fi
    printf "FAIL: mooncake Python package import/API check failed (got '%s')\n" "${out}"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_tools_present || failures=$((failures + 1))
    test_native_binary_bundled || failures=$((failures + 1))
    test_package_import || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
