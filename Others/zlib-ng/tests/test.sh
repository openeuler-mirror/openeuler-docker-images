#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v gcc >/dev/null 2>&1; then
        printf 'FAIL: gcc not found in runtime image\n' >&2
        return 1
    fi

    cat > "${WORK_DIR}/version_check.c" <<'CEOF'
#include <stdio.h>
#include <zlib-ng.h>
int main(void) {
    printf("%s\n", zlibng_version());
    return 0;
}
CEOF

    if ! gcc -O2 -o "${WORK_DIR}/version_check" \
            "${WORK_DIR}/version_check.c" -lz-ng \
            >"${WORK_DIR}/version_compile.log" 2>&1; then
        printf 'FAIL: failed to compile zlib-ng version check: %s\n' \
            "$(cat "${WORK_DIR}/version_compile.log")" >&2
        return 1
    fi

    if output="$("${WORK_DIR}/version_check" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version check exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: zlibng_version() reports exact version: %s\n' "${output}"
}

test_minigzip_roundtrip() {
    local payload="${WORK_DIR}/minigzip_payload.txt"
    local compressed="${WORK_DIR}/minigzip_payload.gz"
    local restored="${WORK_DIR}/minigzip_restored.txt"
    local rc

    printf 'zlib-ng minigzip roundtrip %s\nline two of payload\nline three of payload\n' \
        "${EXPECTED_VERSION}" > "${payload}"

    if minigzip -c "${payload}" > "${compressed}" 2>"${WORK_DIR}/minigzip_c.err"; then
        :
    else
        rc=$?
        printf 'FAIL: minigzip compression exited %s: %s\n' \
            "${rc}" "$(cat "${WORK_DIR}/minigzip_c.err")" >&2
        return 1
    fi

    if [[ ! -s "${compressed}" ]]; then
        printf 'FAIL: minigzip produced empty compressed output\n' >&2
        return 1
    fi

    local magic
    magic="$(od -An -tx1 -N2 "${compressed}" | tr -d ' \n')"
    if [[ "${magic}" != "1f8b" ]]; then
        printf 'FAIL: minigzip output lacks gzip magic 1f8b: got <%s>\n' "${magic}" >&2
        return 1
    fi

    if minigzip -d -c "${compressed}" > "${restored}" 2>"${WORK_DIR}/minigzip_d.err"; then
        :
    else
        rc=$?
        printf 'FAIL: minigzip decompression exited %s: %s\n' \
            "${rc}" "$(cat "${WORK_DIR}/minigzip_d.err")" >&2
        return 1
    fi

    if [[ "$(<"${restored}")" != "$(<"${payload}")" ]]; then
        printf 'FAIL: minigzip roundtrip payload mismatch\n' >&2
        return 1
    fi

    printf 'PASS: minigzip compress/decompress roundtrip restores original data\n'
}

test_minideflate_roundtrip() {
    local payload="${WORK_DIR}/minideflate_payload.txt"
    local compressed="${WORK_DIR}/minideflate_payload.z"
    local restored="${WORK_DIR}/minideflate_restored.txt"
    local rc

    printf 'zlib-ng minideflate roundtrip %s\nsecond line for deflate stream\nthird line for deflate stream\n' \
        "${EXPECTED_VERSION}" > "${payload}"

    if minideflate -c < "${payload}" > "${compressed}" 2>"${WORK_DIR}/minideflate_c.err"; then
        :
    else
        rc=$?
        printf 'FAIL: minideflate compression exited %s: %s\n' \
            "${rc}" "$(cat "${WORK_DIR}/minideflate_c.err")" >&2
        return 1
    fi

    if [[ ! -s "${compressed}" ]]; then
        printf 'FAIL: minideflate produced empty compressed output\n' >&2
        return 1
    fi

    local cmf flg magic
    magic="$(od -An -tx1 -N2 "${compressed}" | tr -d ' \n')"
    cmf=$((16#${magic:0:2}))
    flg=$((16#${magic:2:2}))
    if (( (cmf & 0x0f) != 8 )) || (( cmf > 0x78 )) || (( (cmf * 256 + flg) % 31 != 0 )); then
        printf 'FAIL: minideflate output lacks valid zlib header: got <%s>\n' "${magic}" >&2
        return 1
    fi
    if (( $(stat -c %s "${compressed}") >= $(stat -c %s "${payload}") )); then
        printf 'FAIL: minideflate output is not smaller than payload\n' >&2
        return 1
    fi

    if minideflate -d -c < "${compressed}" > "${restored}" 2>"${WORK_DIR}/minideflate_d.err"; then
        :
    else
        rc=$?
        printf 'FAIL: minideflate decompression exited %s: %s\n' \
            "${rc}" "$(cat "${WORK_DIR}/minideflate_d.err")" >&2
        return 1
    fi

    if [[ "$(<"${restored}")" != "$(<"${payload}")" ]]; then
        printf 'FAIL: minideflate roundtrip payload mismatch\n' >&2
        return 1
    fi

    printf 'PASS: minideflate deflate/inflate roundtrip restores original data\n'
}

test_native_api() {
    local output rc

    cat > "${WORK_DIR}/api_check.c" <<'CEOF'
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <zlib-ng.h>

int main(void) {
    const char *digits = "123456789";
    uint32_t crc = zng_crc32(0, (const uint8_t *)digits, 9);
    uint32_t adler = zng_adler32(1, (const uint8_t *)digits, 9);
    char src[1024];
    size_t src_len = sizeof(src);
    uint8_t comp[2048];
    size_t comp_len = sizeof(comp);
    uint8_t out[2048];
    size_t out_len = sizeof(out);

    memset(src, 'A', src_len);

    if (crc != 0xcbf43926u) {
        fprintf(stderr, "crc32 mismatch: got %08x\n", crc);
        return 1;
    }
    if (adler != 0x091e01deu) {
        fprintf(stderr, "adler32 mismatch: got %08x\n", adler);
        return 1;
    }
    if (zng_compress(comp, &comp_len, (const uint8_t *)src, src_len) != Z_OK) {
        fprintf(stderr, "zng_compress failed\n");
        return 1;
    }
    if (comp_len >= src_len) {
        fprintf(stderr, "zng_compress did not shrink data: %zu >= %zu\n", comp_len, src_len);
        return 1;
    }
    if (comp[0] != 0x78) {
        fprintf(stderr, "zng_compress output lacks zlib header: %02x\n", comp[0]);
        return 1;
    }
    if (zng_uncompress(out, &out_len, comp, comp_len) != Z_OK) {
        fprintf(stderr, "zng_uncompress failed\n");
        return 1;
    }
    if (out_len != src_len || memcmp(out, src, src_len) != 0) {
        fprintf(stderr, "roundtrip mismatch\n");
        return 1;
    }
    printf("OK\n");
    return 0;
}
CEOF

    if ! gcc -O2 -o "${WORK_DIR}/api_check" \
            "${WORK_DIR}/api_check.c" -lz-ng \
            >"${WORK_DIR}/api_compile.log" 2>&1; then
        printf 'FAIL: failed to compile zlib-ng API check: %s\n' \
            "$(cat "${WORK_DIR}/api_compile.log")" >&2
        return 1
    fi

    if output="$("${WORK_DIR}/api_check" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: zlib-ng API check exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "OK" ]]; then
        printf 'FAIL: zlib-ng API check unexpected output: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: native API checksums and zng_compress/zng_uncompress roundtrip\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_minigzip_roundtrip; then
        failures=$((failures + 1))
    fi
    if ! test_minideflate_roundtrip; then
        failures=$((failures + 1))
    fi
    if ! test_native_api; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
