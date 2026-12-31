#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

export PKG_CONFIG_PATH="/usr/local/lib64/pkgconfig${PKG_CONFIG_PATH:+:${PKG_CONFIG_PATH}}"

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local output rc

    if ! command -v pkg-config >/dev/null 2>&1; then
        fail "pkg-config not found in PATH"
        return 1
    fi

    if output="$(pkg-config --modversion libdrm 2>&1)"; then
        :
    else
        rc=$?
        fail "pkg-config --modversion libdrm exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        fail "libdrm version mismatch: expected=<${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: exact libdrm version: %s\n' "${output}"
}

test_pkg_config_interface() {
    local libdir includedir flags rc

    if libdir="$(pkg-config --variable=libdir libdrm 2>&1)"; then
        :
    else
        rc=$?
        fail "pkg-config --variable=libdir libdrm exited ${rc}: ${libdir}"
        return 1
    fi
    if [[ -z "${libdir}" ]]; then
        fail "pkg-config libdir is empty"
        return 1
    fi

    if includedir="$(pkg-config --variable=includedir libdrm 2>&1)"; then
        :
    else
        rc=$?
        fail "pkg-config --variable=includedir libdrm exited ${rc}: ${includedir}"
        return 1
    fi
    if [[ -z "${includedir}" ]]; then
        fail "pkg-config includedir is empty"
        return 1
    fi

    if flags="$(pkg-config --cflags --libs libdrm 2>&1)"; then
        :
    else
        rc=$?
        fail "pkg-config --cflags --libs libdrm exited ${rc}: ${flags}"
        return 1
    fi

    local token
    for token in "-I${includedir}" "-I${includedir}/libdrm" "-L${libdir}" "-ldrm"; do
        if [[ " ${flags} " != *" ${token} "* ]]; then
            fail "pkg-config flags missing <${token}>: <${flags}>"
            return 1
        fi
    done

    printf 'PASS: pkg-config interface libdir=%s includedir=%s flags=%s\n' \
        "${libdir}" "${includedir}" "${flags}"
}

test_installed_artifacts() {
    local libdir includedir patch header

    if ! libdir="$(pkg-config --variable=libdir libdrm 2>&1)"; then
        fail "cannot query libdrm libdir"
        return 1
    fi
    if ! includedir="$(pkg-config --variable=includedir libdrm 2>&1)"; then
        fail "cannot query libdrm includedir"
        return 1
    fi

    for header in \
        "${includedir}/xf86drm.h" \
        "${includedir}/xf86drmMode.h" \
        "${includedir}/libdrm/drm.h" \
        "${includedir}/libdrm/drm_fourcc.h"; do
        if [[ ! -f "${header}" ]]; then
            fail "expected header missing: ${header}"
            return 1
        fi
    done

    patch="${EXPECTED_VERSION##*.}"
    if [[ ! -f "${libdir}/libdrm.so.2.${patch}.0" ]]; then
        fail "versioned shared library missing: ${libdir}/libdrm.so.2.${patch}.0"
        return 1
    fi
    if [[ ! -L "${libdir}/libdrm.so.2" ]]; then
        fail "soname symlink missing: ${libdir}/libdrm.so.2"
        return 1
    fi
    local target
    target="$(readlink -f "${libdir}/libdrm.so.2")"
    if [[ "${target##*/}" != "libdrm.so.2.${patch}.0" ]]; then
        fail "soname symlink points to <${target}>, expected <libdrm.so.2.${patch}.0>"
        return 1
    fi
    if [[ ! -L "${libdir}/libdrm.so" ]]; then
        fail "linker symlink missing: ${libdir}/libdrm.so"
        return 1
    fi
    if [[ ! -f "${libdir}/pkgconfig/libdrm.pc" ]]; then
        fail "pkg-config file missing: ${libdir}/pkgconfig/libdrm.pc"
        return 1
    fi

    printf 'PASS: installed headers, versioned library and symlinks\n'
}

test_library_api() {
    local libdir output rc

    if ! libdir="$(pkg-config --variable=libdir libdrm 2>&1)"; then
        fail "cannot query libdrm libdir for API probe"
        return 1
    fi

    if ! command -v python3 >/dev/null 2>&1; then
        fail "python3 not found in PATH for ctypes library probe"
        return 1
    fi

    if output="$(python3 - "${libdir}/libdrm.so.2" 2>&1 <<'PY'
import ctypes
import sys

lib = ctypes.CDLL(sys.argv[1])


def fourcc(a, b, c, d):
    return ord(a) | (ord(b) << 8) | (ord(c) << 16) | (ord(d) << 24)


lib.drmGetFormatName.argtypes = [ctypes.c_uint32]
lib.drmGetFormatName.restype = ctypes.c_char_p

format_checks = [
    (0, "INVALID"),
    (fourcc("X", "R", "2", "4"), "XR24"),
    (fourcc("N", "V", "1", "2"), "NV12"),
]
for raw, expected in format_checks:
    res = lib.drmGetFormatName(raw)
    actual = res.decode("ascii") if res is not None else None
    if actual != expected:
        raise SystemExit(
            "FAIL: drmGetFormatName(0x%x) expected=<%s> actual=<%s>"
            % (raw, expected, actual)
        )

lib.drmGetFormatModifierName.argtypes = [ctypes.c_uint64]
lib.drmGetFormatModifierName.restype = ctypes.c_char_p
res = lib.drmGetFormatModifierName(0)
actual = res.decode("ascii") if res is not None else None
if actual != "LINEAR":
    raise SystemExit(
        "FAIL: drmGetFormatModifierName(DRM_FORMAT_MOD_LINEAR) expected=<LINEAR> actual=<%s>"
        % actual
    )

lib.drmHashCreate.restype = ctypes.c_void_p
lib.drmHashInsert.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_void_p]
lib.drmHashInsert.restype = ctypes.c_int
lib.drmHashLookup.argtypes = [
    ctypes.c_void_p,
    ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_void_p),
]
lib.drmHashLookup.restype = ctypes.c_int
lib.drmHashDelete.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
lib.drmHashDelete.restype = ctypes.c_int
lib.drmHashDestroy.argtypes = [ctypes.c_void_p]
lib.drmHashDestroy.restype = ctypes.c_int

table = lib.drmHashCreate()
if not table:
    raise SystemExit("FAIL: drmHashCreate returned NULL")

value = ctypes.c_ulong(0x1122334455667788)
vptr = ctypes.c_void_p(ctypes.addressof(value))
key = 42
rc = lib.drmHashInsert(table, key, vptr)
if rc != 0:
    lib.drmHashDestroy(table)
    raise SystemExit("FAIL: drmHashInsert returned %d" % rc)

out = ctypes.c_void_p()
rc = lib.drmHashLookup(table, key, ctypes.byref(out))
if rc != 0 or out.value != vptr.value:
    lib.drmHashDestroy(table)
    raise SystemExit(
        "FAIL: drmHashLookup expected rc=0/value match, got rc=%d value=%s"
        % (rc, out.value)
    )

rc = lib.drmHashInsert(table, key, vptr)
if rc != 1:
    lib.drmHashDestroy(table)
    raise SystemExit("FAIL: duplicate drmHashInsert expected rc=1, got %d" % rc)

rc = lib.drmHashDelete(table, key)
if rc != 0:
    lib.drmHashDestroy(table)
    raise SystemExit("FAIL: drmHashDelete expected rc=0, got %d" % rc)

rc = lib.drmHashLookup(table, key, ctypes.byref(out))
if rc != 1:
    lib.drmHashDestroy(table)
    raise SystemExit(
        "FAIL: drmHashLookup after delete expected rc=1, got %d" % rc
    )

rc = lib.drmHashDestroy(table)
if rc != 0:
    raise SystemExit("FAIL: drmHashDestroy expected rc=0, got %d" % rc)

print("LIBDRM_API_OK")
PY
)"; then
        :
    else
        rc=$?
        fail "libdrm API probe exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "LIBDRM_API_OK" ]]; then
        fail "unexpected libdrm API probe output: <${output}>"
        return 1
    fi

    printf 'PASS: libdrm format naming and hash insert/lookup/delete API calls\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_pkg_config_interface; then
        failures=$((failures + 1))
    fi
    if ! test_installed_artifacts; then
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
