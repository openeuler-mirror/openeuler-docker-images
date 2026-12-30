#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

LIB_NAME="liblzo2.so.2"

test_version() {
    local out rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 is required to load %s\n' "${LIB_NAME}" >&2
        return 1
    fi

    if out="$(python3 - "${LIB_NAME}" <<'EOF'
import ctypes
import sys

try:
    lib = ctypes.CDLL(sys.argv[1])
    lib.lzo_version_string.restype = ctypes.c_char_p
    value = lib.lzo_version_string()
    if value is None:
        raise RuntimeError("lzo_version_string returned NULL")
    print(value.decode("ascii"))
except Exception as exc:
    print(f"FAIL: unable to query liblzo2 version: {exc}", file=sys.stderr)
    sys.exit(1)
EOF
    )"; then
        :
    else
        rc=$?
        printf 'FAIL: version query exited %s\n' "${rc}" >&2
        return 1
    fi

    if [[ "${out}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${out}" >&2
        return 1
    fi

    printf 'PASS: exact lzo version: %s\n' "${out}"
}

test_roundtrip() {
    local rc

    if python3 - "${LIB_NAME}" <<'EOF'
import ctypes
import sys


def fail(message):
    print(f"FAIL: {message}", file=sys.stderr)
    sys.exit(1)


try:
    lib = ctypes.CDLL(sys.argv[1])
    size_t = ctypes.c_size_t
    void_p = ctypes.c_void_p

    lib.lzo1x_1_compress.argtypes = [
        void_p, size_t, void_p, ctypes.POINTER(size_t), void_p
    ]
    lib.lzo1x_1_compress.restype = ctypes.c_int
    lib.lzo1x_decompress_safe.argtypes = [
        void_p, size_t, void_p, ctypes.POINTER(size_t), void_p
    ]
    lib.lzo1x_decompress_safe.restype = ctypes.c_int

    src = (b"hello lzo compression roundtrip " * 100) + bytes(range(256))
    src_len = len(src)
    src_buf = ctypes.create_string_buffer(src, src_len)

    dst_buf = ctypes.create_string_buffer(src_len + src_len // 16 + 64 + 3)
    dst_len = size_t(len(dst_buf))
    wrkmem = ctypes.create_string_buffer(256 * 1024)

    rc = lib.lzo1x_1_compress(
        src_buf, size_t(src_len), dst_buf, ctypes.byref(dst_len), wrkmem
    )
    if rc != 0:
        fail(f"lzo1x_1_compress returned {rc}")
    if dst_len.value >= src_len:
        fail(
            f"compression did not shrink data: "
            f"input={src_len} output={dst_len.value}"
        )

    out_buf = ctypes.create_string_buffer(src_len)
    out_len = size_t(src_len)
    rc = lib.lzo1x_decompress_safe(
        dst_buf, dst_len, out_buf, ctypes.byref(out_len), None
    )
    if rc != 0:
        fail(f"lzo1x_decompress_safe returned {rc}")
    if out_len.value != src_len:
        fail(
            f"decompressed length mismatch: "
            f"expected={src_len} actual={out_len.value}"
        )
    if out_buf.raw[:out_len.value] != src:
        fail("decompressed payload differs from original input")

    print(
        f"PASS: lzo1x roundtrip: compressed {src_len} bytes "
        f"to {dst_len.value} bytes and restored original payload"
    )
except Exception as exc:
    fail(f"unexpected error during lzo roundtrip: {exc}")
EOF
    then
        return 0
    else
        rc=$?
        printf 'FAIL: lzo roundtrip test exited %s\n' "${rc}" >&2
        return 1
    fi
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
