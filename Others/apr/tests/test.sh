#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="apr-1-config"
PREFIX_DIR="/usr/local/apr"
INCLUDE_DIR="${PREFIX_DIR}/include/apr-1"
LIB_DIR="${PREFIX_DIR}/lib"
LIB_FILE="${LIB_DIR}/libapr-1.so"

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

has_token() {
    local needle="$1" haystack="$2" token
    for token in ${haystack}; do
        if [[ "${token}" == "${needle}" ]]; then
            return 0
        fi
    done
    return 1
}

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        fail "apr-1-config not found in PATH"
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        fail "apr-1-config --version exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: apr-1-config --version reports exact version %s\n' "${output}"
}

test_config_layout() {
    local output rc

    if output="$("${BINARY}" --includes 2>&1)"; then
        :
    else
        rc=$?
        fail "apr-1-config --includes exited ${rc}: ${output}"
        return 1
    fi
    if ! has_token "-I${INCLUDE_DIR}" "${output}"; then
        fail "apr-1-config --includes missing -I${INCLUDE_DIR}: ${output}"
        return 1
    fi
    if [[ ! -f "${INCLUDE_DIR}/apr_version.h" ]]; then
        fail "installed header not found: ${INCLUDE_DIR}/apr_version.h"
        return 1
    fi

    if output="$("${BINARY}" --link-ld 2>&1)"; then
        :
    else
        rc=$?
        fail "apr-1-config --link-ld exited ${rc}: ${output}"
        return 1
    fi
    if ! has_token "-L${LIB_DIR}" "${output}"; then
        fail "apr-1-config --link-ld missing -L${LIB_DIR}: ${output}"
        return 1
    fi
    if ! has_token "-lapr-1" "${output}"; then
        fail "apr-1-config --link-ld missing -lapr-1: ${output}"
        return 1
    fi
    if [[ ! -e "${LIB_FILE}" ]]; then
        fail "installed library not found: ${LIB_FILE}"
        return 1
    fi

    printf 'PASS: config flags point to installed APR headers and library\n'
}

test_library_api() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        fail "python3 not found; cannot load libapr-1.so via ctypes"
        return 1
    fi

    if output="$(python3 - "${EXPECTED_VERSION}" "${LIB_FILE}" 2>&1 <<'PY'
import ctypes
import sys

expected = sys.argv[1]
lib_path = sys.argv[2]

try:
    lib = ctypes.CDLL(lib_path)
except OSError as exc:
    print(f"cannot load {lib_path}: {exc}")
    sys.exit(2)

class AprVersion(ctypes.Structure):
    _fields_ = [
        ("major", ctypes.c_int),
        ("minor", ctypes.c_int),
        ("patch", ctypes.c_int),
        ("is_dev", ctypes.c_int),
    ]

lib.apr_version.argtypes = [ctypes.POINTER(AprVersion)]
lib.apr_version.restype = None
lib.apr_version_string.argtypes = []
lib.apr_version_string.restype = ctypes.c_char_p

version = AprVersion()
lib.apr_version(ctypes.byref(version))
raw_version = lib.apr_version_string()
if raw_version is None:
    print("apr_version_string returned NULL")
    sys.exit(3)
version_string = raw_version.decode()
numeric_version = f"{version.major}.{version.minor}.{version.patch}"
if version_string != expected or numeric_version != expected or version.is_dev != 0:
    print(
        f"version mismatch: expected={expected} string={version_string} "
        f"numeric={numeric_version} is_dev={version.is_dev}"
    )
    sys.exit(3)

lib.apr_initialize.argtypes = []
lib.apr_initialize.restype = ctypes.c_int
lib.apr_terminate.argtypes = []
lib.apr_terminate.restype = None
lib.apr_pool_create_ex.argtypes = [
    ctypes.POINTER(ctypes.c_void_p),
    ctypes.c_void_p,
    ctypes.c_void_p,
    ctypes.c_void_p,
]
lib.apr_pool_create_ex.restype = ctypes.c_int
lib.apr_pool_destroy.argtypes = [ctypes.c_void_p]
lib.apr_pool_destroy.restype = None
lib.apr_palloc.argtypes = [ctypes.c_void_p, ctypes.c_size_t]
lib.apr_palloc.restype = ctypes.c_void_p

rc = lib.apr_initialize()
if rc != 0:
    print(f"apr_initialize failed with status {rc}")
    sys.exit(4)

pool = ctypes.c_void_p()
rc = lib.apr_pool_create_ex(ctypes.byref(pool), None, None, None)
if rc != 0 or not pool.value:
    lib.apr_terminate()
    print(f"apr_pool_create failed with status {rc}")
    sys.exit(5)

payload = f"apr-pool:{expected}".encode()
buf = payload + b"\x00"
ptr = lib.apr_palloc(pool, len(buf))
if not ptr:
    lib.apr_pool_destroy(pool)
    lib.apr_terminate()
    print("apr_palloc returned NULL")
    sys.exit(6)

ctypes.memmove(ptr, buf, len(buf))
got = ctypes.string_at(ptr)
lib.apr_pool_destroy(pool)
lib.apr_terminate()

if got != payload:
    print(f"pool payload mismatch: expected={payload!r} actual={got!r}")
    sys.exit(7)

print(f"APR_LIB_OK:{version_string}:{got.decode()}")
PY
)"; then
        :
    else
        rc=$?
        fail "APR library probe exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "APR_LIB_OK:${EXPECTED_VERSION}:apr-pool:${EXPECTED_VERSION}" ]]; then
        fail "unexpected APR library probe output: ${output}"
        return 1
    fi

    printf 'PASS: libapr-1.so reports version and performs pool allocation round-trip\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_config_layout; then
        failures=$((failures + 1))
    fi
    if ! test_library_api; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
