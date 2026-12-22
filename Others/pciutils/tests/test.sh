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

find_bin() {
    local name="$1" p
    if command -v "${name}" >/dev/null 2>&1; then
        command -v "${name}"
        return 0
    fi
    for p in /usr/local/bin/"${name}" /usr/local/sbin/"${name}" \
             /usr/bin/"${name}" /usr/sbin/"${name}" \
             /bin/"${name}" /sbin/"${name}"; do
        if [[ -x "${p}" ]]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_version() {
    local bin output rc ver

    if ! bin="$(find_bin lspci)"; then
        printf 'FAIL: lspci binary not found\n' >&2
        return 1
    fi

    if output="$("${bin}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: lspci --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    ver="${output#lspci version }"
    if [[ "${ver}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${ver}" >&2
        return 1
    fi

    printf 'PASS: exact lspci version: %s\n' "${output}"
}

test_dump_lookup() {
    local bin output rc dump expected

    if ! bin="$(find_bin lspci)"; then
        printf 'FAIL: lspci binary not found\n' >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)"
    dump="${WORK_DIR}/pci-dump.txt"
    cat > "${dump}" <<'EOF'
00:00.0 PCI bridge: Red Hat, Inc. QEMU PCI-PCI bridge
00: 36 1b 01 00 07 00 10 00 00 00 04 06 00 00 01 00
10: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
20: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
30: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
EOF

    if output="$("${bin}" -F "${dump}" -nn 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: lspci -F dump lookup exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    expected='00:00.0 PCI bridge [0604]: Red Hat, Inc. QEMU PCI-PCI bridge [1b36:0001]'
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: dump lookup mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: lspci parsed config dump and resolved IDs: %s\n' "${output}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_dump_lookup; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
