#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

SRC_DIR="/opt/optee_os"
OUT_DIR="${SRC_DIR}/out/arm-plat-vexpress/core"
PLATFORM="vexpress-qemu_armv8a"
TA_TARGET="ta_arm64"

test_source_version() {
    local actual

    if [[ ! -d "${SRC_DIR}/.git" ]]; then
        printf 'FAIL: git source tree not found: %s\n' "${SRC_DIR}" >&2
        return 1
    fi

    if ! actual="$(git -C "${SRC_DIR}" describe --tags --exact-match 2>&1)"; then
        printf 'FAIL: cannot determine source version: %s\n' "${actual}" >&2
        return 1
    fi

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: source version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: source version %s\n' "${actual}"
}

test_rebuild_core() {
    local output f

    if [[ ! -d "${SRC_DIR}" ]]; then
        printf 'FAIL: source directory not found: %s\n' "${SRC_DIR}" >&2
        return 1
    fi

    rm -rf "${SRC_DIR}/out/arm-plat-vexpress"

    if ! output="$(cd "${SRC_DIR}" && make -j"$(nproc)" PLATFORM="${PLATFORM}" CFG_USER_TA_TARGETS="${TA_TARGET}" 2>&1)"; then
        printf 'FAIL: OP-TEE OS build failed:\n%s\n' "${output}" >&2
        return 1
    fi

    if [[ ! -s "${SRC_DIR}/out/arm-plat-vexpress/conf.mk" ]]; then
        printf 'FAIL: configuration was not regenerated for %s\n' "${PLATFORM}" >&2
        return 1
    fi

    for f in "${OUT_DIR}/tee.elf" "${OUT_DIR}/tee.bin"; do
        if [[ ! -s "${f}" ]]; then
            printf 'FAIL: build artifact missing or empty: %s\n' "${f}" >&2
            return 1
        fi
    done

    printf 'PASS: rebuilt tee.elf and tee.bin from source for %s\n' "${PLATFORM}"
}

test_version_artifact() {
    local conf="${SRC_DIR}/out/arm-plat-vexpress/conf.mk"
    local line actual

    if [[ ! -f "${conf}" ]]; then
        printf 'FAIL: generated config not found: %s\n' "${conf}" >&2
        return 1
    fi

    if ! line="$(grep -m1 '^# TEE version ' "${conf}")"; then
        printf 'FAIL: version header missing in %s\n' "${conf}" >&2
        return 1
    fi

    actual="${line#\# TEE version }"
    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: built config version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    if ! python3 - "${OUT_DIR}/tee.elf" "${EXPECTED_VERSION}" <<'PY'
import sys

path, expected = sys.argv[1], sys.argv[2]
with open(path, "rb") as fh:
    data = fh.read()
needle = (expected + " ").encode()
if needle not in data:
    sys.stderr.write("version string %r not found in %s\n" % (needle, path))
    sys.exit(1)
PY
    then
        printf 'FAIL: embedded version in tee.elf does not match %s\n' "${EXPECTED_VERSION}" >&2
        return 1
    fi

    printf 'PASS: built version %s\n' "${actual}"
}

test_elf_architecture() {
    local elf="${OUT_DIR}/tee.elf"

    if ! python3 - "${elf}" <<'PY'
import struct
import sys

path = sys.argv[1]
with open(path, "rb") as fh:
    header = fh.read(64)
if header[:4] != b"\x7fELF":
    sys.stderr.write("not an ELF file: %s\n" % path)
    sys.exit(1)
if header[4] != 2 or header[5] != 1:
    sys.stderr.write("expected 64-bit little-endian ELF, got class=%d data=%d\n" %
                     (header[4], header[5]))
    sys.exit(1)
machine = struct.unpack_from("<H", header, 18)[0]
if machine != 183:
    sys.stderr.write("expected EM_AARCH64 (183), got %d\n" % machine)
    sys.exit(1)
PY
    then
        printf 'FAIL: tee.elf is not an AArch64 ELF binary\n' >&2
        return 1
    fi

    printf 'PASS: tee.elf is AArch64 ELF\n'
}

test_tee_bin_parser() {
    local parser="${SRC_DIR}/scripts/tee_bin_parser.py"
    local output

    if [[ ! -f "${parser}" ]]; then
        printf 'FAIL: parser script not found: %s\n' "${parser}" >&2
        return 1
    fi

    if ! output="$(python3 "${parser}" --input "${OUT_DIR}/tee.bin" 2>&1)"; then
        printf 'FAIL: tee_bin_parser.py exited non-zero: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *$'Magic: \t\t0x4554504f'* ]]; then
        printf 'FAIL: unexpected tee.bin magic in parser output:\n%s\n' "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *$'Version: \t0x01'* ]]; then
        printf 'FAIL: unexpected tee.bin format version in parser output:\n%s\n' "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *$'ArchID: \t0x01'* ]]; then
        printf 'FAIL: tee.bin is not AArch64 image in parser output:\n%s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: tee.bin parser reports OPTE v1 AArch64 image\n'
}

main() {
    local failures=0

    if ! test_source_version; then
        failures=$((failures + 1))
    fi
    if ! test_rebuild_core; then
        failures=$((failures + 1))
    fi
    if ! test_version_artifact; then
        failures=$((failures + 1))
    fi
    if ! test_elf_architecture; then
        failures=$((failures + 1))
    fi
    if ! test_tee_bin_parser; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
