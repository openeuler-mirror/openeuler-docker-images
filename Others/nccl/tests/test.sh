#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
        WORK_DIR=""
    fi
}
trap cleanup EXIT

find_ncclparam() {
    local p
    if command -v ncclparam >/dev/null 2>&1; then
        command -v ncclparam
        return 0
    fi
    for p in /usr/local/bin/ncclparam /usr/bin/ncclparam; do
        if [[ -x "${p}" ]]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_pkgconfig_version() {
    local output rc

    if ! command -v pkg-config >/dev/null 2>&1; then
        printf 'FAIL: pkg-config not found in image\n' >&2
        return 1
    fi

    if output="$(pkg-config --modversion nccl 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --modversion nccl exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: nccl pkg-config version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact nccl pkg-config version: %s\n' "${output}"
}

test_library_version_api() {
    local cflags_libs rc maj min pat expected_code expected src bin output

    if ! command -v gcc >/dev/null 2>&1; then
        printf 'FAIL: gcc not found in image\n' >&2
        return 1
    fi

    if [[ "${EXPECTED_VERSION}" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
        maj="${BASH_REMATCH[1]}"
        min="${BASH_REMATCH[2]}"
        pat="${BASH_REMATCH[3]}"
    else
        printf 'FAIL: EXPECTED_VERSION is not major.minor.patch: %s\n' \
            "${EXPECTED_VERSION}" >&2
        return 1
    fi

    if (( 10#${maj} <= 2 && 10#${min} <= 8 )); then
        expected_code=$(( 10#${maj} * 1000 + 10#${min} * 100 + 10#${pat} ))
    else
        expected_code=$(( 10#${maj} * 10000 + 10#${min} * 100 + 10#${pat} ))
    fi

    if cflags_libs="$(pkg-config --cflags --libs nccl 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --cflags --libs nccl exited %s: %s\n' \
            "${rc}" "${cflags_libs}" >&2
        return 1
    fi

    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)"
    fi
    src="${WORK_DIR}/nccl_probe.c"
    bin="${WORK_DIR}/nccl_probe"

    cat > "${src}" <<'CPROBE'
#include <stdio.h>
#include <nccl.h>

int main(void)
{
    int version = -1;
    ncclResult_t res = ncclGetVersion(&version);

    if (res != ncclSuccess) {
        printf("ncclGetVersion failed rc=%d\n", (int)res);
        return 1;
    }

    printf("version=%d code=%d header=%d.%d.%d error=%s\n",
           version, NCCL_VERSION_CODE,
           NCCL_MAJOR, NCCL_MINOR, NCCL_PATCH,
           ncclGetErrorString(ncclSuccess));
    return 0;
}
CPROBE

    local flags=()
    read -r -a flags <<< "${cflags_libs}"
    if ! gcc "${src}" "${flags[@]}" -o "${bin}" 2>&1; then
        printf 'FAIL: failed to compile/link NCCL probe using pkg-config flags: %s\n' \
            "${cflags_libs}" >&2
        return 1
    fi

    if output="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: NCCL API probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected="version=${expected_code} code=${expected_code} header=${maj}.${min}.${pat} error=no error"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: NCCL API probe mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: ncclGetVersion/NCCL_VERSION_CODE match and libnccl links and runs: %s\n' \
        "${output}"
}

test_ncclparam_registry() {
    local bin output rc

    if ! bin="$(find_ncclparam)"; then
        printf 'FAIL: ncclparam binary not found\n' >&2
        return 1
    fi

    if output="$(NCCL_DEBUG=INFO "${bin}" -l 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: ncclparam -l exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"NCCL_DEBUG (ncclDebugLogLevel)"* ]]; then
        printf 'FAIL: ncclparam -l output missing NCCL_DEBUG registry entry: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"Current value=INFO set_by=EnvPlugin"* ]]; then
        printf 'FAIL: ncclparam -l did not resolve NCCL_DEBUG=INFO from environment: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: ncclparam -l dumps parameter registry and resolves NCCL_DEBUG=INFO\n'
}

main() {
    local failures=0

    if ! test_pkgconfig_version; then
        failures=$((failures + 1))
    fi
    if ! test_library_version_api; then
        failures=$((failures + 1))
    fi
    if ! test_ncclparam_registry; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
