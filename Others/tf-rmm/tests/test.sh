#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BUILD_DIR="/opt/tf-rmm/build/Release"
BUNDLE_TOOL="/opt/tf-rmm/app/bundle_app_rmm.py"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc
    local elf_path="${BUILD_DIR}/rmm_core.elf"

    if [[ ! -f "${elf_path}" ]]; then
        printf 'FAIL: prebuilt firmware ELF missing: %s\n' "${elf_path}" >&2
        return 1
    fi

    if output="$(python3 - "${elf_path}" <<'PY' 2>&1
import re
import sys

from elftools.elf.elffile import ELFFile

elf_path = sys.argv[1]
try:
    with open(elf_path, "rb") as fh:
        elf = ELFFile(fh)
        machine = elf.header["e_machine"]
        if machine != "EM_AARCH64":
            print(f"unexpected ELF machine: {machine}")
            sys.exit(1)
        rodata = elf.get_section_by_name(".rodata")
        if rodata is None:
            print("missing .rodata section in rmm_core.elf")
            sys.exit(1)
        data = rodata.data()
except OSError as exc:
    print(f"cannot read {elf_path}: {exc}")
    sys.exit(1)

versions = set()
for token in data.split(b"\x00"):
    if not token:
        continue
    try:
        text = token.decode("ascii")
    except UnicodeDecodeError:
        continue
    match = re.fullmatch(r"tf-rmm-v([0-9]+\.[0-9]+\.[0-9]+)", text)
    if match:
        versions.add(match.group(1))

if not versions:
    print("no project version string found in rmm_core.elf .rodata")
    sys.exit(1)
if len(versions) != 1:
    print(f"expected exactly one embedded version, found: {sorted(versions)}")
    sys.exit(1)
print(next(iter(versions)))
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: version probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact embedded version: %s\n' "${output}"
}

test_firmware_bundle() {
    local output rc

    if [[ ! -d "${BUILD_DIR}" ]]; then
        printf 'FAIL: build output directory missing: %s\n' "${BUILD_DIR}" >&2
        return 1
    fi

    if output="$(python3 - "${BUILD_DIR}" <<'PY' 2>&1
import struct
import sys

from elftools.elf.elffile import ELFFile

build_dir = sys.argv[1]
img_path = f"{build_dir}/rmm.img"
core_img_path = f"{build_dir}/rmm_core.img"
core_elf_path = f"{build_dir}/rmm_core.elf"

APP_HEADER_MAGIC = 0x000E10ABB4EAD000
APP_HEADER_VERSION = 1
GRANULE_SIZE = 4096
RMM_BIN_ALIGNMENT = 64 * 1024
APP_COUNT = 3
HEADER_FMT = "<QQL32sLQ14Q80sQ"
HEADER_SIZE = struct.calcsize(HEADER_FMT)

try:
    with open(img_path, "rb") as fh:
        image = fh.read()
    with open(core_img_path, "rb") as fh:
        core_img = fh.read()
    with open(core_elf_path, "rb") as fh:
        elf = ELFFile(fh)
        if elf.header["e_machine"] != "EM_AARCH64":
            print(f"rmm_core.elf has unexpected machine: {elf.header['e_machine']}")
            sys.exit(1)
except OSError as exc:
    print(f"cannot read build artifact: {exc}")
    sys.exit(1)

if HEADER_SIZE != 264:
    print(f"internal header layout error: size={HEADER_SIZE}")
    sys.exit(1)
if not image or not core_img:
    print("rmm.img or rmm_core.img is empty")
    sys.exit(1)

branch_word = struct.unpack("<I", image[:4])[0]
if (branch_word & 0xFC000000) != 0x94000000:
    print(f"first instruction is not a BL instruction: 0x{branch_word:08x}")
    sys.exit(1)
rmm_core_start = (branch_word & 0x03FFFFFF) * 4
if rmm_core_start <= 0 or (rmm_core_start % RMM_BIN_ALIGNMENT) != 0:
    print(f"rmm core offset is not 64KB aligned: 0x{rmm_core_start:x}")
    sys.exit(1)
if rmm_core_start > len(image):
    print(f"rmm core offset beyond image size: 0x{rmm_core_start:x}")
    sys.exit(1)

def aligned(value):
    return (value % GRANULE_SIZE) == 0

cursor = 0
apps = []
for index in range(APP_COUNT):
    if cursor + HEADER_SIZE > rmm_core_start:
        print(f"app header {index} overlaps RMM core at 0x{cursor:x}")
        sys.exit(1)
    fields = struct.unpack(HEADER_FMT, image[cursor:cursor + HEADER_SIZE])
    (padding, magic, version, name_bytes, app_id, app_len,
     text_offset, text_va, text_size,
     rodata_offset, rodata_va, rodata_size,
     data_offset, data_va, data_size,
     bss_va, bss_size, shared_va,
     stack_pages, heap_pages, reserved, magic2) = fields
    name = name_bytes.split(b"\x00", 1)[0].decode("ascii", "replace")

    if magic != APP_HEADER_MAGIC or magic2 != APP_HEADER_MAGIC:
        print(f"app[{index}] {name}: bad header magic 0x{magic:016x}/0x{magic2:016x}")
        sys.exit(1)
    if version != APP_HEADER_VERSION:
        print(f"app[{index}] {name}: bad header version 0x{version:x}")
        sys.exit(1)
    if name_bytes[31] != 0 or not name:
        print(f"app[{index}] {name}: app name is not a valid NUL-terminated string")
        sys.exit(1)
    if not all(aligned(v) for v in (
            app_len, text_offset, text_va, text_size,
            rodata_offset, rodata_va, rodata_size,
            data_offset, data_va, data_size,
            bss_va, bss_size, shared_va)):
        print(f"app[{index}] {name}: unaligned header field")
        sys.exit(1)
    if (text_offset + text_size) != rodata_offset:
        print(f"app[{index}] {name}: text/rodata section layout mismatch")
        sys.exit(1)
    if (rodata_offset + rodata_size) != data_offset:
        print(f"app[{index}] {name}: rodata/data section layout mismatch")
        sys.exit(1)
    if (text_va + text_size) != rodata_va:
        print(f"app[{index}] {name}: text/rodata VA layout mismatch")
        sys.exit(1)
    if (rodata_va + rodata_size) != data_va:
        print(f"app[{index}] {name}: rodata/data VA layout mismatch")
        sys.exit(1)
    if (data_va + data_size) != bss_va:
        print(f"app[{index}] {name}: data/bss VA layout mismatch")
        sys.exit(1)
    if (bss_va + bss_size) != shared_va:
        print(f"app[{index}] {name}: bss/shared VA layout mismatch")
        sys.exit(1)
    if (data_offset + data_size + GRANULE_SIZE) != app_len:
        print(f"app[{index}] {name}: app_len does not match section sizes")
        sys.exit(1)
    if cursor + app_len > rmm_core_start:
        print(f"app[{index}] {name}: app_len crosses into RMM core")
        sys.exit(1)

    apps.append((name, app_id, app_len))
    cursor += app_len

expected_core_start = ((cursor + RMM_BIN_ALIGNMENT - 1) // RMM_BIN_ALIGNMENT) * RMM_BIN_ALIGNMENT
if expected_core_start != rmm_core_start:
    print(
        f"unexpected bytes between last app and RMM core: "
        f"apps_end=0x{cursor:x} aligned=0x{expected_core_start:x} "
        f"branch=0x{rmm_core_start:x}"
    )
    sys.exit(1)
if image[rmm_core_start:] != core_img:
    print("appended RMM core image does not match rmm_core.img")
    sys.exit(1)
if len(set(a[1] for a in apps)) != APP_COUNT:
    print(f"app ids are not unique: {[a[1] for a in apps]}")
    sys.exit(1)

print(
    "validated {count} app headers ({apps}) and core offset 0x{offset:x}".format(
        count=len(apps),
        apps=", ".join(f"{n}:{i}" for n, i, _ in apps),
        offset=rmm_core_start,
    )
)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: firmware bundle validation exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    printf 'PASS: prebuilt rmm.img bundle is valid: %s\n' "${output}"
}

test_bundle_tool() {
    local output rc

    if [[ ! -f "${BUNDLE_TOOL}" ]]; then
        printf 'FAIL: bundle tool missing: %s\n' "${BUNDLE_TOOL}" >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)"

    if output="$(python3 - "${WORK_DIR}" <<'PY' 2>&1
import sys

work_dir = sys.argv[1]
with open(f"{work_dir}/app1.bin", "wb") as fh:
    fh.write(bytes(8) + bytes(i % 251 for i in range(5000)))
with open(f"{work_dir}/app2.bin", "wb") as fh:
    fh.write(bytes([0xBB]) * 3000)
with open(f"{work_dir}/rmm.bin", "wb") as fh:
    fh.write(bytes([0xCC]) * 1024)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: cannot create bundle test fixtures (rc=%s): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if output="$(python3 "${BUNDLE_TOOL}" \
        --out-bin "${WORK_DIR}/out.img" \
        --rmm-bin "${WORK_DIR}/rmm.bin" \
        "${WORK_DIR}/app1.bin" \
        "${WORK_DIR}/app2.bin" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bundle_app_rmm.py exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$(python3 - "${WORK_DIR}" <<'PY' 2>&1
import struct
import sys

work_dir = sys.argv[1]
with open(f"{work_dir}/app1.bin", "rb") as fh:
    app1 = fh.read()
with open(f"{work_dir}/app2.bin", "rb") as fh:
    app2 = fh.read()
with open(f"{work_dir}/rmm.bin", "rb") as fh:
    rmm = fh.read()
with open(f"{work_dir}/out.img", "rb") as fh:
    out = fh.read()

alignment = 64 * 1024
apps_size = len(app1) + len(app2)
expected_offset = ((apps_size + alignment - 1) // alignment) * alignment
expected_word = 0x94000000 | (expected_offset // 4)
actual_word = struct.unpack("<I", out[:4])[0]

if actual_word != expected_word:
    print(f"branch instruction mismatch: expected 0x{expected_word:08x} actual 0x{actual_word:08x}")
    sys.exit(1)

if out[4:8] != bytes(4):
    print(f"header padding bytes 4..7 are not zero: {out[4:8].hex()}")
    sys.exit(1)
first_payload = app1[8:]
pos = 8
if out[pos:pos + len(first_payload)] != first_payload:
    print("first app payload was not copied after the BL instruction and padding")
    sys.exit(1)
pos += len(first_payload)
if out[pos:pos + len(app2)] != app2:
    print("second app binary was not copied intact")
    sys.exit(1)
pos += len(app2)
if out[pos:expected_offset] != bytes(expected_offset - pos):
    print("alignment padding between apps and RMM core is not zero-filled")
    sys.exit(1)
if out[expected_offset:] != rmm:
    print("RMM core binary was not appended at the aligned offset")
    sys.exit(1)
if len(out) != expected_offset + len(rmm):
    print(f"unexpected output size: {len(out)}")
    sys.exit(1)
print(f"bundle offset 0x{expected_offset:x}, size {len(out)}")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: bundle tool output validation exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    printf 'PASS: bundle_app_rmm.py produced valid bundle: %s\n' "${output}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_firmware_bundle; then
        failures=$((failures + 1))
    fi
    if ! test_bundle_tool; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
