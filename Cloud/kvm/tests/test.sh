#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

KERNEL_DIR="/opt/kvm-${EXPECTED_VERSION}"
KVM_STAT="/usr/local/bin/kvm_stat"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

ensure_work_dir() {
    if [[ -n "${WORK_DIR}" ]]; then
        return 0
    fi
    if ! WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/oe-kvm-test.XXXXXX")"; then
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    fi
}

test_version() {
    local output rc

    if [[ ! -d "${KERNEL_DIR}" ]]; then
        printf 'FAIL: kernel source tree not found: %s\n' "${KERNEL_DIR}" >&2
        return 1
    fi

    if output="$(make -C "${KERNEL_DIR}" -s kernelversion 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: make kernelversion exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: kernel version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact kernel version: %s\n' "${output}"
}

test_vmlinux_artifact() {
    local header

    if [[ ! -s "${KERNEL_DIR}/vmlinux" ]]; then
        printf 'FAIL: built vmlinux artifact missing or empty: %s/vmlinux\n' \
            "${KERNEL_DIR}" >&2
        return 1
    fi

    if header="$(readelf -h "${KERNEL_DIR}/vmlinux" 2>&1)"; then
        :
    else
        printf 'FAIL: readelf failed on vmlinux: %s\n' "${header}" >&2
        return 1
    fi

    if [[ ! "${header}" =~ Type:[[:space:]]+(EXEC|DYN) ]]; then
        printf 'FAIL: vmlinux is not a linked ELF image: %s\n' "${header}" >&2
        return 1
    fi

    printf 'PASS: vmlinux is a linked ELF kernel image\n'
}

test_kvm_stat() {
    local output rc debugfs

    if [[ ! -x "${KVM_STAT}" ]]; then
        printf 'FAIL: kvm_stat is not installed as an executable: %s\n' \
            "${KVM_STAT}" >&2
        return 1
    fi

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 interpreter required by kvm_stat is missing\n' >&2
        return 1
    fi

    if ! ensure_work_dir; then
        return 1
    fi

    debugfs="${WORK_DIR}/debugfs"
    mkdir -p "${debugfs}/kvm/1234-vm" || {
        printf 'FAIL: could not create synthetic debugfs tree\n' >&2
        return 1
    }
    printf '42\n' > "${debugfs}/kvm/exits"
    printf '7\n' > "${debugfs}/kvm/1234-vm/exits"
    printf 'debugfs %s debugfs rw 0 0\n' "${debugfs}" > "${WORK_DIR}/mounts"

    if output="$(python3 - "${KVM_STAT}" "${WORK_DIR}" <<'PY'
import builtins
import os
import runpy
import sys

script = sys.argv[1]
root = sys.argv[2]
mounts = os.path.join(root, "mounts")
real_open = builtins.open


def fake_open(file, *args, **kwargs):
    if str(file) == "/proc/mounts":
        return real_open(mounts, *args, **kwargs)
    return real_open(file, *args, **kwargs)


builtins.open = fake_open
real_uname = os.uname


def fake_uname():
    result = list(real_uname())
    result[4] = "aarch64"
    return os.uname_result(result)


os.uname = fake_uname
sys.argv = [script, "--once", "--debugfs", "--debugfs-include-past"]
try:
    runpy.run_path(script, run_name="__main__")
except SystemExit as exc:
    if exc.code not in (0, None):
        raise
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: kvm_stat batch run exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -Eq '^exits[[:space:]]+7([[:space:]]|$)' <<< "${output}"; then
        printf 'FAIL: kvm_stat did not report exits=7 from debugfs data: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: kvm_stat reads debugfs statistics and reports exits=7\n'
}

test_external_module_build() {
    local build_output rc module_strings vermagic_lines line matched=0
    local module_dir

    if ! command -v make >/dev/null 2>&1 || ! command -v gcc >/dev/null 2>&1; then
        printf 'FAIL: required kernel build tools (make/gcc) not found\n' >&2
        return 1
    fi

    if ! ensure_work_dir; then
        return 1
    fi

    module_dir="${WORK_DIR}/module"
    mkdir -p "${module_dir}" || {
        printf 'FAIL: could not create module build directory\n' >&2
        return 1
    }

    cat > "${module_dir}/oe_test_mod.c" <<'EOF'
#include <linux/init.h>
#include <linux/module.h>

static int __init oe_test_mod_init(void)
{
    return 0;
}

static void __exit oe_test_mod_exit(void)
{
}

module_init(oe_test_mod_init);
module_exit(oe_test_mod_exit);

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("openEuler KVM image build test module");
EOF

    cat > "${module_dir}/Makefile" <<'EOF'
obj-m := oe_test_mod.o
EOF

    if build_output="$(make -C "${KERNEL_DIR}" M="${module_dir}" modules 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: external module build exited %s:\n%s\n' \
            "${rc}" "${build_output}" >&2
        return 1
    fi

    if [[ ! -s "${module_dir}/oe_test_mod.ko" ]]; then
        printf 'FAIL: external module oe_test_mod.ko was not produced:\n%s\n' \
            "${build_output}" >&2
        return 1
    fi

    if ! readelf -h "${module_dir}/oe_test_mod.ko" >/dev/null 2>&1; then
        printf 'FAIL: built oe_test_mod.ko is not a valid ELF object\n' >&2
        return 1
    fi

    module_strings="$(strings "${module_dir}/oe_test_mod.ko")"
    vermagic_lines=""
    while IFS= read -r line; do
        case "${line}" in
            vermagic=*) vermagic_lines+="${line}"$'\n' ;;
        esac
    done <<< "${module_strings}"
    if [[ -z "${vermagic_lines}" ]]; then
        printf 'FAIL: no vermagic found in oe_test_mod.ko\n' >&2
        return 1
    fi

    while IFS= read -r line; do
        if [[ "${line}" == "vermagic=${EXPECTED_VERSION}" || \
              "${line}" == "vermagic=${EXPECTED_VERSION} "* ]]; then
            matched=1
        fi
    done <<< "${vermagic_lines}"

    if (( matched == 0 )); then
        printf 'FAIL: module vermagic mismatch: expected release <%s> actual <%s>\n' \
            "${EXPECTED_VERSION}" "${vermagic_lines}" >&2
        return 1
    fi

    printf 'PASS: external module built against kernel %s (vermagic %s)\n' \
        "${EXPECTED_VERSION}" "${vermagic_lines}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_vmlinux_artifact; then
        failures=$((failures + 1))
    fi
    if ! test_kvm_stat; then
        failures=$((failures + 1))
    fi
    if ! test_external_module_build; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
