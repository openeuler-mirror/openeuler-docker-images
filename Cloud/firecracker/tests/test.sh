#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

TMP_TEST_DIR="$(mktemp -d)"
cleanup() {
    rm -rf "${TMP_TEST_DIR}"
}
trap cleanup EXIT

test_binaries_present() {
    local bin missing=0

    for bin in firecracker jailer cpu-template-helper snapshot-editor rebase-snap seccompiler-bin; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            printf 'FAIL: required binary not found: %s\n' "${bin}" >&2
            missing=$((missing + 1))
        fi
    done

    if (( missing > 0 )); then
        return 1
    fi

    printf 'PASS: all firecracker binaries present\n'
}

test_firecracker_version() {
    local output rc first_line

    output="$(firecracker --version 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: firecracker --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"

    if [[ "${first_line}" != "Firecracker v${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: firecracker version mismatch: expected=<%s> actual=<%s>\n' \
            "Firecracker v${EXPECTED_VERSION}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: firecracker exact version: %s\n' "${first_line}"
}

test_jailer_version() {
    local output rc

    output="$(jailer --version 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: jailer --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "Jailer v${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: jailer version mismatch: expected=<%s> actual=<%s>\n' \
            "Jailer v${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: jailer exact version: %s\n' "${output}"
}

test_cpu_template_helper_version() {
    local output rc

    output="$(cpu-template-helper --version 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: cpu-template-helper --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "cpu-template-helper v${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: cpu-template-helper version mismatch: expected=<%s> actual=<%s>\n' \
            "cpu-template-helper v${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: cpu-template-helper exact version: %s\n' "${output}"
}

test_snapshot_editor_version() {
    local output rc

    output="$(snapshot-editor --version 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: snapshot-editor --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "snapshot-editor v${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: snapshot-editor version mismatch: expected=<%s> actual=<%s>\n' \
            "snapshot-editor v${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: snapshot-editor exact version: %s\n' "${output}"
}

test_rebase_snap_version() {
    local output rc first_line

    output="$(rebase-snap --version 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: rebase-snap --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"

    if [[ "${first_line}" != "Rebase_snap v${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: rebase-snap version mismatch: expected=<%s> actual=<%s>\n' \
            "Rebase_snap v${EXPECTED_VERSION}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: rebase-snap exact version: %s\n' "${first_line}"
}

test_seccompiler_compile() {
    local arch input_file output_file split_output bpf_file
    local output rc output_size bpf_size last_code
    local bad_input bad_output

    case "$(uname -m)" in
        x86_64) arch="x86_64" ;;
        aarch64) arch="aarch64" ;;
        *)
            printf 'FAIL: unsupported architecture for seccompiler: %s\n' "$(uname -m)" >&2
            return 1
            ;;
    esac

    input_file="${TMP_TEST_DIR}/seccomp_filter.json"
    output_file="${TMP_TEST_DIR}/seccomp_filter.out"
    split_output="${TMP_TEST_DIR}/seccomp_split.out"
    bpf_file="${TMP_TEST_DIR}/vmm.bpf"

    printf '%s\n' '{"vmm":{"default_action":{"errno":1},"filter_action":"allow","filter":[{"syscall":"read"},{"syscall":"write"}]}}' > "${input_file}"

    output="$(seccompiler-bin --target-arch "${arch}" --input-file "${input_file}" --output-file "${output_file}" 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: seccompiler-bin compile exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${output_file}" ]]; then
        printf 'FAIL: seccompiler-bin produced no output at %s\n' "${output_file}" >&2
        return 1
    fi

    output_size="$(wc -c < "${output_file}")"
    if (( output_size < 8 )); then
        printf 'FAIL: seccompiler-bin output too small: %s bytes\n' "${output_size}" >&2
        return 1
    fi

    output="$(seccompiler-bin --target-arch "${arch}" --input-file "${input_file}" --output-file "${split_output}" --split-output 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: seccompiler-bin --split-output exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -f "${bpf_file}" ]]; then
        printf 'FAIL: seccompiler-bin did not write raw BPF file at %s\n' "${bpf_file}" >&2
        return 1
    fi

    bpf_size="$(wc -c < "${bpf_file}")"
    if (( bpf_size < 24 || bpf_size % 8 != 0 )); then
        printf 'FAIL: seccompiler-bin raw BPF file has invalid size: %s bytes\n' "${bpf_size}" >&2
        return 1
    fi

    last_code="$(od -An -tu2 -j $((bpf_size - 8)) -N2 "${bpf_file}")"
    last_code="${last_code//[[:space:]]/}"
    if [[ "${last_code}" != "6" ]]; then
        printf 'FAIL: seccompiler-bin raw BPF file does not end with BPF_RET instruction (code=<%s>)\n' \
            "${last_code}" >&2
        return 1
    fi

    bad_input="${TMP_TEST_DIR}/seccomp_bad.json"
    bad_output="${TMP_TEST_DIR}/seccomp_bad.out"
    printf '%s\n' '{"vmm":{"default_action":{"errno":1},"filter_action":"allow","filter":[{"syscall":"definitely_not_a_syscall"}]}}' > "${bad_input}"

    output="$(seccompiler-bin --target-arch "${arch}" --input-file "${bad_input}" --output-file "${bad_output}" 2>&1)"
    rc=$?
    if (( rc == 0 )); then
        printf 'FAIL: seccompiler-bin accepted unknown syscall input: %s\n' "${output}" >&2
        return 1
    fi

    if [[ -e "${bad_output}" ]]; then
        printf 'FAIL: seccompiler-bin created output for invalid input at %s\n' "${bad_output}" >&2
        return 1
    fi

    printf 'PASS: seccompiler-bin compiled filter for %s (%s bytes bitcode, %s bytes raw BPF) and rejected unknown syscall (exit %s)\n' \
        "${arch}" "${output_size}" "${bpf_size}" "${rc}"
}

main() {
    local failures=0

    if ! test_binaries_present; then
        failures=$((failures + 1))
    fi
    if ! test_firecracker_version; then
        failures=$((failures + 1))
    fi
    if ! test_jailer_version; then
        failures=$((failures + 1))
    fi
    if ! test_cpu_template_helper_version; then
        failures=$((failures + 1))
    fi
    if ! test_snapshot_editor_version; then
        failures=$((failures + 1))
    fi
    if ! test_rebase_snap_version; then
        failures=$((failures + 1))
    fi
    if ! test_seccompiler_compile; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
