#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

CUDA_HOME="${CUDA_HOME:-/usr/local/cuda}"
TMP_TEST_DIR="$(mktemp -d)"

cleanup() {
    rm -rf "${TMP_TEST_DIR}"
}
trap cleanup EXIT

test_version_metadata() {
    local cuda_h cudart_h cuda_version cudart_version major minor patch derived

    cuda_h="${CUDA_HOME}/include/cuda.h"
    cudart_h="${CUDA_HOME}/include/cuda_runtime_api.h"

    if [[ ! -r "${cuda_h}" || ! -r "${cudart_h}" ]]; then
        printf 'FAIL: CUDA headers not found under %s\n' "${CUDA_HOME}" >&2
        return 1
    fi

    cuda_version="$(awk '/^#define[[:space:]]+CUDA_VERSION[[:space:]]+/{print $3; exit}' "${cuda_h}")"
    cudart_version="$(awk '/^#define[[:space:]]+CUDART_VERSION[[:space:]]+/{print $3; exit}' "${cudart_h}")"

    if [[ -z "${cuda_version}" || "${cuda_version}" != "${cudart_version}" ]]; then
        printf 'FAIL: inconsistent CUDA version macros: CUDA_VERSION=<%s> CUDART_VERSION=<%s>\n' \
            "${cuda_version}" "${cudart_version}" >&2
        return 1
    fi

    major=$((cuda_version / 1000))
    minor=$(((cuda_version % 1000) / 10))
    patch=$((cuda_version % 10))
    derived="${major}.${minor}.${patch}"

    if [[ "${derived}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: CUDA version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${derived}" >&2
        return 1
    fi

    printf 'PASS: CUDA version metadata matches %s\n' "${derived}"
}

test_nvcc_version() {
    local nvcc output expected_release

    if ! nvcc="$(command -v nvcc 2>/dev/null)"; then
        printf 'FAIL: nvcc not found in PATH\n' >&2
        return 1
    fi

    if ! output="$("${nvcc}" --version 2>&1)"; then
        printf 'FAIL: nvcc --version failed: %s\n' "${output}" >&2
        return 1
    fi

    expected_release="${EXPECTED_VERSION%.*}"
    if [[ "${output}" != *"release ${expected_release}"* ]]; then
        printf 'FAIL: nvcc release mismatch: expected=<%s> output=<%s>\n' \
            "${expected_release}" "${output}" >&2
        return 1
    fi

    printf 'PASS: nvcc reports release %s\n' "${expected_release}"
}

test_cuda_libraries() {
    local lib missing=0

    for lib in libcudart.so libcublas.so libcufft.so libcurand.so libcusparse.so; do
        if [[ ! -e "${CUDA_HOME}/lib64/${lib}" ]]; then
            printf 'FAIL: missing CUDA library: %s\n' "${lib}" >&2
            missing=$((missing + 1))
        fi
    done

    if (( missing > 0 )); then
        return 1
    fi

    printf 'PASS: core CUDA libraries present\n'
}

test_compile_and_run() {
    local src="${TMP_TEST_DIR}/cuda_ver.cu"
    local bin="${TMP_TEST_DIR}/cuda_ver"
    local output rc expected_code

    cat > "${src}" <<'CUDAEOF'
#include <cstdio>
#include <cuda_runtime_api.h>

__global__ void dummy_kernel(int *value) {
    if (value != nullptr) {
        *value = 1;
    }
}

int main() {
    int version = 0;
    cudaError_t err = cudaRuntimeGetVersion(&version);
    if (err != cudaSuccess) {
        printf("error: %s\n", cudaGetErrorString(err));
        return 1;
    }
    printf("%d\n", version);
    return 0;
}
CUDAEOF

    if ! nvcc -o "${bin}" "${src}" >/dev/null 2>&1; then
        printf 'FAIL: nvcc failed to compile a CUDA program\n' >&2
        return 1
    fi

    output="$("${bin}" 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: CUDA runtime program exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected_code="$(awk -F. '{print $1 * 1000 + $2 * 10 + $3}' <<< "${EXPECTED_VERSION}")"
    if [[ "${output}" != "${expected_code}" ]]; then
        printf 'FAIL: cudaRuntimeGetVersion mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_code}" "${output}" >&2
        return 1
    fi

    printf 'PASS: nvcc compiled and CUDA runtime reports %s\n' "${output}"
}

main() {
    local failed=0

    test_version_metadata || failed=1
    test_nvcc_version || failed=1
    test_cuda_libraries || failed=1
    test_compile_and_run || failed=1

    return "${failed}"
}

main "$@"
