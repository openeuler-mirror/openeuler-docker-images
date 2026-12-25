#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

KERNEL_DIR="/opt/openanolis-${EXPECTED_VERSION}"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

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

test_built_kernel_artifacts() {
    local header module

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

    if [[ ! -s "${KERNEL_DIR}/.config" ]]; then
        printf 'FAIL: kernel .config missing or empty: %s/.config\n' \
            "${KERNEL_DIR}" >&2
        return 1
    fi

    module="$(find "${KERNEL_DIR}" -type f -name '*.ko' -size +0c 2>/dev/null | head -n 1)"
    if [[ -z "${module}" ]]; then
        printf 'FAIL: no built kernel module (*.ko) found under %s\n' \
            "${KERNEL_DIR}" >&2
        return 1
    fi

    printf 'PASS: linked vmlinux ELF image and built module present (%s)\n' \
        "${module#"${KERNEL_DIR}/"}"
}

test_external_module_build() {
    local build_output rc module_strings vermagic_lines line matched=0

    if ! command -v make >/dev/null 2>&1 || ! command -v gcc >/dev/null 2>&1; then
        printf 'FAIL: required kernel build tools (make/gcc) not found\n' >&2
        return 1
    fi

    if ! WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/oe-openanolis-module.XXXXXX")"; then
        printf 'FAIL: could not create temporary build directory\n' >&2
        return 1
    fi

    cat > "${WORK_DIR}/oe_test_mod.c" <<'EOF'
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
MODULE_DESCRIPTION("openanolis kernel image build test module");
EOF

    cat > "${WORK_DIR}/Makefile" <<'EOF'
obj-m := oe_test_mod.o
EOF

    if build_output="$(make -C "${KERNEL_DIR}" M="${WORK_DIR}" modules 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: external module build exited %s:\n%s\n' \
            "${rc}" "${build_output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/oe_test_mod.ko" ]]; then
        printf 'FAIL: external module oe_test_mod.ko was not produced:\n%s\n' \
            "${build_output}" >&2
        return 1
    fi

    if ! readelf -h "${WORK_DIR}/oe_test_mod.ko" >/dev/null 2>&1; then
        printf 'FAIL: built oe_test_mod.ko is not a valid ELF object\n' >&2
        return 1
    fi

    if ! module_strings="$(strings "${WORK_DIR}/oe_test_mod.ko" 2>&1)"; then
        printf 'FAIL: strings failed on oe_test_mod.ko: %s\n' \
            "${module_strings}" >&2
        return 1
    fi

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

    printf 'PASS: external module built against openanolis kernel %s (vermagic %s)\n' \
        "${EXPECTED_VERSION}" "${vermagic_lines}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_built_kernel_artifacts; then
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
