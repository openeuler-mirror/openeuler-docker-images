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

test_library_version_and_crc() {
    local src="${WORK_DIR}/isal_api_test.c"
    local bin="${WORK_DIR}/isal_api_test"
    local output version_out crc_out rc

    cat > "${src}" <<'EOF'
#include <stdio.h>
#include <stdint.h>
#include <isa-l.h>
#include <isa-l/isal_api.h>
#include <isa-l/crc.h>

int main(void)
{
    unsigned char buf[48];
    uint32_t crc;
    unsigned int i;

    for (i = 0; i < sizeof(buf); i++)
        buf[i] = (unsigned char) i;

    crc = crc32_ieee(0x12345678u, buf, sizeof(buf));
    printf("version=%s crc=0x%08x\n", isal_get_version_str(), (unsigned int) crc);

    if (crc != 0x2ceadbe3u)
        return 1;
    return 0;
}
EOF

    if ! command -v gcc >/dev/null 2>&1; then
        printf 'FAIL: gcc is not available to build the ISA-L API test\n' >&2
        return 1
    fi

    if ! gcc "${src}" -o "${bin}" -lisal; then
        printf 'FAIL: failed to compile and link ISA-L API test against -lisal\n' >&2
        return 1
    fi

    if output="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: ISA-L API test exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" =~ ^version=([^[:space:]]+)[[:space:]]crc=(0x[0-9a-f]+)$ ]]; then
        version_out="${BASH_REMATCH[1]}"
        crc_out="${BASH_REMATCH[2]}"
    else
        printf 'FAIL: unexpected ISA-L API output: <%s>\n' "${output}" >&2
        return 1
    fi

    if [[ "${version_out}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: ISA-L version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version_out}" >&2
        return 1
    fi

    if [[ "${crc_out}" != "0x2ceadbe3" ]]; then
        printf 'FAIL: ISA-L crc32_ieee mismatch: expected=<0x2ceadbe3> actual=<%s>\n' \
            "${crc_out}" >&2
        return 1
    fi

    printf 'PASS: ISA-L library version %s and crc32_ieee vector\n' "${EXPECTED_VERSION}"
    return 0
}

test_igzip_version() {
    local output
    local expected="igzip command line interface ${EXPECTED_VERSION}"

    if ! command -v igzip >/dev/null 2>&1; then
        printf 'FAIL: igzip binary not found\n' >&2
        return 1
    fi

    output="$(igzip --version 2>&1)"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: igzip version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: igzip reports version %s\n' "${EXPECTED_VERSION}"
    return 0
}

test_igzip_roundtrip() {
    local input="${WORK_DIR}/input.txt"
    local compressed="${WORK_DIR}/input.txt.gz"
    local output="${WORK_DIR}/output.txt"
    local i

    if ! command -v igzip >/dev/null 2>&1; then
        printf 'FAIL: igzip binary not found\n' >&2
        return 1
    fi

    for i in {1..2000}; do
        printf 'ISA-L igzip functional payload line %04d version %s\n' "${i}" "${EXPECTED_VERSION}"
    done > "${input}"

    if ! igzip -c "${input}" > "${compressed}"; then
        printf 'FAIL: igzip failed to compress %s\n' "${input}" >&2
        return 1
    fi

    if ! igzip -d -c "${compressed}" > "${output}"; then
        printf 'FAIL: igzip failed to decompress %s\n' "${compressed}" >&2
        return 1
    fi

    if [[ "$(sha256sum < "${input}")" != "$(sha256sum < "${output}")" ]]; then
        printf 'FAIL: igzip decompressed output differs from original input\n' >&2
        return 1
    fi

    printf 'PASS: igzip compress/decompress round-trip\n'
    return 0
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/isa-l-test.XXXXXX")"

    if ! test_library_version_and_crc; then
        failures=$((failures + 1))
    fi
    if ! test_igzip_version; then
        failures=$((failures + 1))
    fi
    if ! test_igzip_roundtrip; then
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
