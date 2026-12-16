#!/bin/bash

if [[ -z "${EXPECTED_VERSION:-}" ]]; then
    printf 'FAIL: EXPECTED_VERSION is required\n' >&2
    exit 1
fi

KERNEL_DIR="/opt/linux-${EXPECTED_VERSION}"
WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

expected_kernel_release() {
    if [[ "${EXPECTED_VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        printf '%s\n' "${EXPECTED_VERSION}"
    elif [[ "${EXPECTED_VERSION}" =~ ^[0-9]+\.[0-9]+$ ]]; then
        printf '%s.0\n' "${EXPECTED_VERSION}"
    else
        printf 'FAIL: unsupported EXPECTED_VERSION format: <%s>\n' \
            "${EXPECTED_VERSION}" >&2
        return 1
    fi
}

test_version() {
    local expected_release output rc

    if [[ ! -d "${KERNEL_DIR}" ]]; then
        printf 'FAIL: kernel source tree not found: %s\n' "${KERNEL_DIR}" >&2
        return 1
    fi

    if ! expected_release="$(expected_kernel_release)"; then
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

    if [[ "${output}" != "${expected_release}" ]]; then
        printf 'FAIL: kernel version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_release}" "${output}" >&2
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

test_external_module_build() {
    local expected_release build_output rc module_strings vermagic_lines line matched=0

    if ! expected_release="$(expected_kernel_release)"; then
        return 1
    fi

    if ! command -v make >/dev/null 2>&1 || ! command -v gcc >/dev/null 2>&1; then
        printf 'FAIL: required kernel build tools (make/gcc) not found\n' >&2
        return 1
    fi

    if ! WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/oe-linux-module.XXXXXX")"; then
        printf 'FAIL: could not create temporary build directory\n' >&2
        return 1
    fi

    cat > "${WORKDIR}/oe_test_mod.c" <<'EOF'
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
MODULE_DESCRIPTION("openEuler kernel image build test module");
EOF

    cat > "${WORKDIR}/Makefile" <<'EOF'
obj-m := oe_test_mod.o
EOF

    if build_output="$(make -C "${KERNEL_DIR}" M="${WORKDIR}" modules 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: external module build exited %s:\n%s\n' \
            "${rc}" "${build_output}" >&2
        return 1
    fi

    if [[ ! -s "${WORKDIR}/oe_test_mod.ko" ]]; then
        printf 'FAIL: external module oe_test_mod.ko was not produced:\n%s\n' \
            "${build_output}" >&2
        return 1
    fi

    if ! readelf -h "${WORKDIR}/oe_test_mod.ko" >/dev/null 2>&1; then
        printf 'FAIL: built oe_test_mod.ko is not a valid ELF object\n' >&2
        return 1
    fi

    module_strings="$(strings "${WORKDIR}/oe_test_mod.ko")"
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
        if [[ "${line}" == "vermagic=${expected_release}" || \
              "${line}" == "vermagic=${expected_release} "* ]]; then
            matched=1
        fi
    done <<< "${vermagic_lines}"

    if (( matched == 0 )); then
        printf 'FAIL: module vermagic mismatch: expected release <%s> actual <%s>\n' \
            "${expected_release}" "${vermagic_lines}" >&2
        return 1
    fi

    printf 'PASS: external module built against kernel %s (vermagic %s)\n' \
        "${expected_release}" "${vermagic_lines}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_vmlinux_artifact; then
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
