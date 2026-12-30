#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PKG_CONFIG_BIN="pkg-config"
PKG_MODULE="gmp"
LIB_PATH=""

cleanup() {
    LIB_PATH=""
}
trap cleanup EXIT

require_cmd() {
    local cmd="$1"
    if ! command -v "${cmd}" >/dev/null 2>&1; then
        printf 'FAIL: required command not found: %s\n' "${cmd}" >&2
        return 1
    fi
}

test_version() {
    local output rc

    require_cmd "${PKG_CONFIG_BIN}" || return 1

    if output="$("${PKG_CONFIG_BIN}" --modversion "${PKG_MODULE}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --modversion %s exited %s: %s\n' \
            "${PKG_MODULE}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version from pkg-config: %s\n' "${output}"
}

test_pkgconfig_interface() {
    local libdir includedir flags rc

    require_cmd "${PKG_CONFIG_BIN}" || return 1

    if ! "${PKG_CONFIG_BIN}" --exists "${PKG_MODULE}" 2>/dev/null; then
        printf 'FAIL: pkg-config cannot resolve module %s\n' "${PKG_MODULE}" >&2
        return 1
    fi

    if libdir="$("${PKG_CONFIG_BIN}" --variable=libdir "${PKG_MODULE}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --variable=libdir %s exited %s: %s\n' \
            "${PKG_MODULE}" "${rc}" "${libdir}" >&2
        return 1
    fi
    if includedir="$("${PKG_CONFIG_BIN}" --variable=includedir "${PKG_MODULE}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --variable=includedir %s exited %s: %s\n' \
            "${PKG_MODULE}" "${rc}" "${includedir}" >&2
        return 1
    fi
    if flags="$("${PKG_CONFIG_BIN}" --cflags --libs "${PKG_MODULE}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --cflags --libs %s exited %s: %s\n' \
            "${PKG_MODULE}" "${rc}" "${flags}" >&2
        return 1
    fi

    if [[ " ${flags} " != *" -lgmp "* ]]; then
        printf 'FAIL: pkg-config libs missing -lgmp: <%s>\n' "${flags}" >&2
        return 1
    fi

    if [[ ! -f "${includedir}/gmp.h" ]]; then
        printf 'FAIL: GMP header not found: %s/gmp.h\n' "${includedir}" >&2
        return 1
    fi

    if [[ ! -e "${libdir}/libgmp.so" ]]; then
        printf 'FAIL: GMP linker library not found: %s/libgmp.so\n' "${libdir}" >&2
        return 1
    fi

    LIB_PATH="${libdir}/libgmp.so"
    printf 'PASS: pkg-config resolves GMP header and library: %s\n' "${flags}"
}

test_core_arithmetic() {
    local output rc

    require_cmd python3 || return 1

    if [[ -z "${LIB_PATH}" ]]; then
        if LIB_PATH="$("${PKG_CONFIG_BIN}" --variable=libdir "${PKG_MODULE}" 2>/dev/null)/libgmp.so"; then
            :
        fi
    fi
    if [[ ! -e "${LIB_PATH}" ]]; then
        printf 'FAIL: GMP shared library not available: %s\n' "${LIB_PATH}" >&2
        return 1
    fi

    if output="$(python3 - "${LIB_PATH}" "${EXPECTED_VERSION}" 2>&1 <<'PY'
import ctypes
import sys

lib_path = sys.argv[1]
expected_version = sys.argv[2]

lib = ctypes.CDLL(lib_path)

actual_version = ctypes.c_char_p.in_dll(lib, "__gmp_version").value.decode("ascii")
if actual_version != expected_version:
    sys.exit("libgmp version mismatch: expected=%r actual=%r" % (expected_version, actual_version))

lib.__gmpz_init.argtypes = [ctypes.c_void_p]
lib.__gmpz_init.restype = None
lib.__gmpz_clear.argtypes = [ctypes.c_void_p]
lib.__gmpz_clear.restype = None
lib.__gmpz_set_str.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
lib.__gmpz_set_str.restype = ctypes.c_int
lib.__gmpz_add.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p]
lib.__gmpz_add.restype = None
lib.__gmpz_mul.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p]
lib.__gmpz_mul.restype = None
lib.__gmpz_fac_ui.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
lib.__gmpz_fac_ui.restype = None
lib.__gmpz_get_str.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p]
lib.__gmpz_get_str.restype = ctypes.c_void_p

def new_mpz():
    return ctypes.create_string_buffer(64)

def set_dec(value, text):
    rc = lib.__gmpz_set_str(value, text.encode("ascii"), 10)
    if rc != 0:
        sys.exit("mpz_set_str failed for %s: rc=%d" % (text, rc))

def to_dec(value):
    buf = ctypes.create_string_buffer(4096)
    ptr = lib.__gmpz_get_str(buf, 10, value)
    if not ptr:
        sys.exit("mpz_get_str returned NULL")
    return ctypes.string_at(ptr).decode("ascii")

a = new_mpz()
b = new_mpz()
prod = new_mpz()
total = new_mpz()
fact = new_mpz()
for value in (a, b, prod, total, fact):
    lib.__gmpz_init(value)

try:
    set_dec(a, "123456789012345678901234567890")
    set_dec(b, "987654321098765432109876543210")

    lib.__gmpz_add(total, a, b)
    expected_sum = "1111111110111111111011111111100"
    actual_sum = to_dec(total)
    if actual_sum != expected_sum:
        sys.exit("mpz_add mismatch: expected=%s actual=%s" % (expected_sum, actual_sum))

    lib.__gmpz_mul(prod, a, b)
    expected_product = "121932631137021795226185032733622923332237463801111263526900"
    actual_product = to_dec(prod)
    if actual_product != expected_product:
        sys.exit("mpz_mul mismatch: expected=%s actual=%s" % (expected_product, actual_product))

    lib.__gmpz_fac_ui(fact, 30)
    expected_factorial = "265252859812191058636308480000000"
    actual_factorial = to_dec(fact)
    if actual_factorial != expected_factorial:
        sys.exit("mpz_fac_ui mismatch: expected=%s actual=%s" % (expected_factorial, actual_factorial))
finally:
    for value in (a, b, prod, total, fact):
        lib.__gmpz_clear(value)

print("libgmp=%s add/mul/fac_ui arbitrary-precision checks ok" % actual_version)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: GMP arithmetic probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    printf 'PASS: core GMP arithmetic: %s\n' "${output}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_pkgconfig_interface; then
        failures=$((failures + 1))
    fi
    if ! test_core_arithmetic; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
