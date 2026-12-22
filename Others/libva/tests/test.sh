#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PC_NAME="libva"
LIBDIR=""
INCLUDEDIR=""

test_version() {
    local output rc

    if ! command -v pkg-config >/dev/null 2>&1; then
        printf 'FAIL: pkg-config not found in PATH\n' >&2
        return 1
    fi

    if output="$(pkg-config --variable=libva_version "${PC_NAME}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config libva_version query exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: libva version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact libva version: %s\n' "${output}"
}

test_pkg_config_interface() {
    local output rc va_version_header va_version direct_va_version flags

    if output="$(pkg-config --variable=libdir "${PC_NAME}" 2>&1)"; then
        LIBDIR="${output}"
    else
        rc=$?
        printf 'FAIL: pkg-config libdir query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$(pkg-config --variable=includedir "${PC_NAME}" 2>&1)"; then
        INCLUDEDIR="${output}"
    else
        rc=$?
        printf 'FAIL: pkg-config includedir query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ -z "${LIBDIR}" || -z "${INCLUDEDIR}" ]]; then
        printf 'FAIL: empty pkg-config paths: libdir=<%s> includedir=<%s>\n' \
            "${LIBDIR}" "${INCLUDEDIR}" >&2
        return 1
    fi

    if [[ ! -f "${LIBDIR}/libva.so.2" ]]; then
        printf 'FAIL: libva shared library not installed: %s/libva.so.2\n' \
            "${LIBDIR}" >&2
        return 1
    fi

    if [[ ! -e "${LIBDIR}/libva.so" ]]; then
        printf 'FAIL: libva linker symlink not installed: %s/libva.so\n' \
            "${LIBDIR}" >&2
        return 1
    fi

    va_version_header="${INCLUDEDIR}/va/va_version.h"
    if [[ ! -f "${va_version_header}" ]]; then
        printf 'FAIL: libva version header not installed: %s\n' \
            "${va_version_header}" >&2
        return 1
    fi

    if [[ ! -f "${INCLUDEDIR}/va/va.h" ]]; then
        printf 'FAIL: libva public header not installed: %s/va/va.h\n' \
            "${INCLUDEDIR}" >&2
        return 1
    fi

    if output="$(pkg-config --modversion "${PC_NAME}" 2>&1)"; then
        va_version="${output}"
    else
        rc=$?
        printf 'FAIL: pkg-config modversion query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    direct_va_version="$(sed -nE 's/^#define[[:space:]]+VA_VERSION_S[[:space:]]+"([^"]+)".*/\1/p' "${va_version_header}")"
    if [[ -z "${direct_va_version}" ]]; then
        printf 'FAIL: VA_VERSION_S not found in %s\n' "${va_version_header}" >&2
        return 1
    fi

    if [[ "${va_version}" != "${direct_va_version}" ]]; then
        printf 'FAIL: VA-API version mismatch: pkg-config=<%s> header=<%s>\n' \
            "${va_version}" "${direct_va_version}" >&2
        return 1
    fi

    if output="$(pkg-config --cflags --libs "${PC_NAME}" 2>&1)"; then
        flags="${output}"
    else
        rc=$?
        printf 'FAIL: pkg-config flags query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ " ${flags} " != *" -I${INCLUDEDIR} "* ]]; then
        printf 'FAIL: pkg-config cflags missing -I%s: %s\n' "${INCLUDEDIR}" "${flags}" >&2
        return 1
    fi

    if [[ " ${flags} " != *" -L${LIBDIR} "* ]]; then
        printf 'FAIL: pkg-config libs missing -L%s: %s\n' "${LIBDIR}" "${flags}" >&2
        return 1
    fi

    if [[ " ${flags} " != *" -lva "* ]]; then
        printf 'FAIL: pkg-config libs missing -lva: %s\n' "${flags}" >&2
        return 1
    fi

    printf 'PASS: pkg-config interface: libdir=%s includedir=%s va_api=%s\n' \
        "${LIBDIR}" "${INCLUDEDIR}" "${va_version}"
}

test_core_library_api() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in PATH for ctypes library probe\n' >&2
        return 1
    fi

    if output="$(python3 - "${LIBDIR}/libva.so.2" 2>&1 <<'PY'
import ctypes
import sys

lib = ctypes.CDLL(sys.argv[1])

lib.vaErrorStr.argtypes = [ctypes.c_int]
lib.vaErrorStr.restype = ctypes.c_char_p

def as_text(raw, label):
    if raw is None:
        raise SystemExit(f"FAIL: {label} returned NULL")
    return raw.decode("utf-8")

checks = [
    ("vaErrorStr(0)", as_text(lib.vaErrorStr(0), "vaErrorStr(0)"), "success (no error)"),
    ("vaErrorStr(1)", as_text(lib.vaErrorStr(1), "vaErrorStr(1)"), "operation failed"),
    ("vaErrorStr(3)", as_text(lib.vaErrorStr(3), "vaErrorStr(3)"), "invalid VADisplay"),
]

for label, actual, expected in checks:
    if actual != expected:
        raise SystemExit(
            f"FAIL: {label} mismatch: expected=<{expected}> actual=<{actual}>"
        )

print("VA_LIBRARY_API_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: runtime libva API probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "VA_LIBRARY_API_OK" ]]; then
        printf 'FAIL: unexpected libva API probe output: <%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: runtime libva library API calls\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_pkg_config_interface; then
        failures=$((failures + 1))
    fi
    if ! test_core_library_api; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
