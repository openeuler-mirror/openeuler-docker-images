#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

DEAL_II_PREFIX="/opt/dealii"
CONFIG_H="${DEAL_II_PREFIX}/include/deal.II/base/config.h"

test_version() {
    local cfg version

    cfg="${CONFIG_H}"
    if [ ! -f "${cfg}" ]; then
        printf 'FAIL: config.h not found at %s\n' "${cfg}" >&2
        return 1
    fi

    version="$(sed -n 's/^[[:space:]]*#define[[:space:]]\+DEAL_II_PACKAGE_VERSION[[:space:]]\+"\([^"]*\)".*/\1/p' "${cfg}")"
    if [ -z "${version}" ]; then
        printf 'FAIL: DEAL_II_PACKAGE_VERSION macro not found in %s\n' "${cfg}" >&2
        return 1
    fi

    if [ "${version}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" >&2
        return 1
    fi

    printf 'PASS: exact deal.II version: %s\n' "${version}"
}

test_library_links() {
    local dir lib ldd_out

    lib=""
    for dir in "${DEAL_II_PREFIX}/lib" "${DEAL_II_PREFIX}/lib64"; do
        if [ -f "${dir}/libdeal_II.so" ]; then
            lib="${dir}/libdeal_II.so"
            break
        fi
    done
    if [ -z "${lib}" ]; then
        printf 'FAIL: libdeal_II.so not found under %s\n' "${DEAL_II_PREFIX}" >&2
        return 1
    fi

    if ! command -v ldd >/dev/null 2>&1; then
        printf 'FAIL: ldd not found on PATH\n' >&2
        return 1
    fi

    ldd_out="$(ldd "${lib}" 2>&1 || true)"

    if printf '%s\n' "${ldd_out}" | grep -qi 'not found'; then
        printf 'FAIL: libdeal_II.so has unresolved dependencies\n' >&2
        printf '%s\n' "${ldd_out}" >&2
        return 1
    fi

    if ! printf '%s\n' "${ldd_out}" | grep -q 'libmpi'; then
        printf 'FAIL: libdeal_II.so does not link against the MPI runtime\n' >&2
        printf '%s\n' "${ldd_out}" >&2
        return 1
    fi

    printf 'PASS: libdeal_II.so is loadable and links the MPI runtime\n'
}

test_configured_features() {
    local cfg feat missing

    cfg="${CONFIG_H}"
    if [ ! -f "${cfg}" ]; then
        printf 'FAIL: config.h not found at %s\n' "${cfg}" >&2
        return 1
    fi

    missing=""
    for feat in DEAL_II_WITH_MPI DEAL_II_WITH_LAPACK DEAL_II_WITH_ZLIB; do
        if ! grep -qE "^[[:space:]]*#define[[:space:]]+${feat}([[:space:]]|$)" "${cfg}"; then
            missing="${missing} ${feat}"
        fi
    done

    if [ -n "${missing}" ]; then
        printf 'FAIL: configured features missing in config.h:%s\n' "${missing}" >&2
        return 1
    fi

    printf 'PASS: MPI, LAPACK and zlib support are compiled in\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_library_links; then
        failures=$((failures + 1))
    fi
    if ! test_configured_features; then
        failures=$((failures + 1))
    fi

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi

    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"