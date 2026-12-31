#!/bin/bash
# KunpengTest functional test for the openEuler maca-sdk image.
# No MetaX GPU is required: package metadata, SDK layout, runtime tool and
# compiler toolchain are verified inside the image.
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

ARCH="$(uname -m)"
EXPECTED_SDK_VERSION=""
case "${EXPECTED_VERSION}" in
    3.7|3.7.2.0)
        case "${ARCH}" in
            aarch64) EXPECTED_SDK_VERSION="3.7.0.38" ;;
            *) EXPECTED_SDK_VERSION="3.7.2.0" ;;
        esac
        ;;
esac

MACA_ROOT="/opt/maca"
WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_package_version() {
    local pkg actual sdk_file
    if [ -z "${EXPECTED_SDK_VERSION}" ]; then
        printf 'FAIL: no pinned SDK version mapping for image version <%s>\n' "${EXPECTED_VERSION}"
        return 1
    fi
    pkg="maca-sdk-${ARCH}"
    if ! actual="$(rpm -q --qf '%{VERSION}' "${pkg}" 2>/dev/null)"; then
        printf 'FAIL: package %s is not installed\n' "${pkg}"
        return 1
    fi
    if [ "${actual}" != "${EXPECTED_SDK_VERSION}" ]; then
        printf 'FAIL: %s version %s does not match expected %s\n' "${pkg}" "${actual}" "${EXPECTED_SDK_VERSION}"
        return 1
    fi
    if [ ! -f "${MACA_ROOT}/Version.txt" ]; then
        printf 'FAIL: missing %s/Version.txt\n' "${MACA_ROOT}"
        return 1
    fi
    sdk_file="$(tr -d ' \r\n' < "${MACA_ROOT}/Version.txt")"
    if [ "${sdk_file}" != "Version:${EXPECTED_SDK_VERSION}" ]; then
        printf 'FAIL: Version.txt reports %s, expected Version:%s\n' "${sdk_file}" "${EXPECTED_SDK_VERSION}"
        return 1
    fi
    printf 'PASS: package %s version %s matches expected %s\n' "${pkg}" "${actual}" "${EXPECTED_SDK_VERSION}"
    return 0
}

test_sdk_layout() {
    local path
    for path in \
        "${MACA_ROOT}/lib/libmcruntime.so" \
        "${MACA_ROOT}/include/mcc/mcc_api.h" \
        "${MACA_ROOT}/mxgpu_llvm/bin/mxcc" \
        "${MACA_ROOT}/bin/macainfo"; do
        if [ ! -e "${path}" ]; then
            printf 'FAIL: expected SDK artifact missing: %s\n' "${path}"
            return 1
        fi
    done
    if [ ! -x "${MACA_ROOT}/mxgpu_llvm/bin/mxcc" ] || [ ! -x "${MACA_ROOT}/bin/macainfo" ]; then
        printf 'FAIL: expected SDK binaries are not executable\n'
        return 1
    fi
    printf 'PASS: MACA SDK runtime, headers and compiler artifacts are present\n'
    return 0
}

test_runtime_libraries() {
    local out
    out="$(ldd "${MACA_ROOT}/lib/libmcruntime.so" 2>&1 || true)"
    if printf '%s\n' "${out}" | grep -q 'not found'; then
        printf 'FAIL: unresolved shared library dependencies for libmcruntime.so:\n%s\n' "${out}"
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -q 'libmxc-runtime64'; then
        printf 'FAIL: libmcruntime.so does not link the MACA runtime library\n'
        return 1
    fi
    printf 'PASS: libmcruntime.so dependencies resolve inside the image\n'
    return 0
}

test_mxcc_version() {
    local out
    out="$("${MACA_ROOT}/mxgpu_llvm/bin/mxcc" --version 2>&1 || true)"
    if ! printf '%s\n' "${out}" | grep -q 'mxcc version'; then
        printf 'FAIL: mxcc --version did not print version information\n'
        return 1
    fi
    printf 'PASS: mxcc --version reports %s\n' "$(printf '%s\n' "${out}" | head -n 1)"
    return 0
}

test_mxcc_compile_and_run() {
    local src bin out
    WORKDIR="$(mktemp -d)"
    src="${WORKDIR}/hello.c"
    bin="${WORKDIR}/hello"
    printf '#include <stdio.h>\nint main(void){puts("maca-toolchain-ok");return 0;}\n' > "${src}"
    if ! "${MACA_ROOT}/mxgpu_llvm/bin/mxcc" "${src}" -o "${bin}" > "${WORKDIR}/compile.log" 2>&1; then
        printf 'FAIL: mxcc failed to compile a host program: %s\n' "$(cat "${WORKDIR}/compile.log")"
        return 1
    fi
    if [ ! -x "${bin}" ]; then
        printf 'FAIL: mxcc did not produce an executable\n'
        return 1
    fi
    out="$("${bin}" 2>&1)"
    if [ "${out}" != "maca-toolchain-ok" ]; then
        printf 'FAIL: compiled program output mismatch: %s\n' "${out}"
        return 1
    fi
    printf 'PASS: mxcc compiles and runs a host program\n'
    return 0
}

main() {
    local failures=0
    test_package_version || failures=$((failures + 1))
    test_sdk_layout || failures=$((failures + 1))
    test_runtime_libraries || failures=$((failures + 1))
    test_mxcc_version || failures=$((failures + 1))
    test_mxcc_compile_and_run || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
