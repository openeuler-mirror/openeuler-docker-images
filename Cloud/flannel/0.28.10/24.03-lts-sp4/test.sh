#!/bin/bash
# KunpengTest: version-evidence=upstream
# Flannel is built in the Dockerfile with plain `go build`; pkg/version.Version
# defaults to "dev", so the image embeds no semantic version. The pipeline
# verifies the release version against upstream tag v${EXPECTED_VERSION}.
# This script keeps the EXPECTED_VERSION guard and performs functional checks.

EXPECTED_VERSION="${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# 测试脚本在镜像内直接执行 flannel 二进制。

BINARY="flannel"
BINARY_PATH="/usr/bin/flannel"

# 测试1: 二进制存在验证
test_binary_exists() {
    if command -v "${BINARY}" >/dev/null 2>&1 || [ -x "${BINARY_PATH}" ]; then
        echo "PASS: binary exists"
        return 0
    else
        echo "FAIL: binary not found"
        return 1
    fi
}

# 测试2: --version 参数可执行验证（上游未注入语义版本，版本由流水线核对）
test_version() {
    local output status
    output=$("${BINARY_PATH}" --version 2>&1)
    status=$?
    output="${output//$'\n'/ }"
    if [ "${status}" -eq 0 ] && [ -n "${output}" ]; then
        echo "PASS: version flag runs and reports '${output}'"
        return 0
    fi
    echo "FAIL: version flag failed (status ${status}, output '${output}')"
    return 1
}

# 测试3: 基本功能验证（--help 输出核心参数）
test_function() {
    local output
    output=$("${BINARY_PATH}" --help 2>&1 || true)
    if printf '%s\n' "${output}" | grep -q 'Usage:' && \
       printf '%s\n' "${output}" | grep -q -- '--kube-subnet-mgr' && \
       printf '%s\n' "${output}" | grep -q -- '--subnet-file' && \
       printf '%s\n' "${output}" | grep -q -- '--etcd-endpoints'; then
        echo "PASS: basic function test (--help lists core flags)"
        return 0
    else
        echo "FAIL: basic function test - help output missing expected flags"
        return 1
    fi
}

main() {
    local failures=0

    test_binary_exists || failures=$((failures + 1))
    test_version || failures=$((failures + 1))
    test_function || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    else
        echo "TESTS_FAILED: ${failures} failures"
        return 1
    fi
}

main "$@"
