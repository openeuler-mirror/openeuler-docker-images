#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

FUSERMOUNT3_BIN="/usr/local/bin/fusermount3"
MOUNT_FUSE3_BIN="/usr/local/sbin/mount.fuse3"
LIBDIR="/usr/local/lib"

resolve_bin() {
    local name="$1" path="$2"
    if command -v "${name}" >/dev/null 2>&1; then
        printf '%s\n' "${name}"
        return 0
    fi
    if [ -x "${path}" ]; then
        printf '%s\n' "${path}"
        return 0
    fi
    return 1
}

test_version() {
    local fuser output rc
    fuser="$(resolve_bin fusermount3 "${FUSERMOUNT3_BIN}")" || {
        printf 'FAIL: fusermount3 not found\n'
        return 1
    }
    if output="$("${fuser}" -V 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: fusermount3 -V exited %s: %s\n' "${rc}" "${output}"
        return 1
    fi
    if [ "${output}" = "fusermount3 version: ${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact version: %s\n' "${output}"
        return 0
    fi
    printf 'FAIL: version mismatch: expected=<fusermount3 version: %s> actual=<%s>\n' \
        "${EXPECTED_VERSION}" "${output}"
    return 1
}

test_library() {
    local soname versioned
    versioned="libfuse3.so.${EXPECTED_VERSION}"
    if [ ! -e "${LIBDIR}/${versioned}" ]; then
        printf 'FAIL: versioned shared library missing: %s\n' \
            "${LIBDIR}/${versioned}"
        return 1
    fi
    soname="$(readlink "${LIBDIR}/libfuse3.so" 2>/dev/null || true)"
    if [ -z "${soname}" ] || [ ! -e "${LIBDIR}/${soname}" ]; then
        printf 'FAIL: library SONAME symlink missing: %s -> %s\n' \
            "${LIBDIR}/libfuse3.so" "${soname:-<none>}"
        return 1
    fi
    printf 'PASS: libfuse3 shared library %s present with SONAME %s\n' \
        "${versioned}" "${soname}"
}

test_mount_helper() {
    local mf output rc
    mf="$(resolve_bin mount.fuse3 "${MOUNT_FUSE3_BIN}")" || {
        printf 'FAIL: mount.fuse3 not found\n'
        return 1
    }
    if output="$("${mf}" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [ "${rc}" -ne 1 ]; then
        printf 'FAIL: mount.fuse3 without arguments exited %s (expected 1): %s\n' \
            "${rc}" "${output}"
        return 1
    fi
    case "${output}" in
        *"destination [-t type] [-o opt[,opts...]]"*) ;;
        *)
            printf 'FAIL: mount.fuse3 usage output unexpected: %s\n' "${output}"
            return 1
            ;;
    esac
    printf 'PASS: mount.fuse3 loads libfuse3 and reports usage\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_library; then
        failures=$((failures + 1))
    fi
    if ! test_mount_helper; then
        failures=$((failures + 1))
    fi

    if [ "${failures}" -gt 0 ]; then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
