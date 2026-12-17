#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

TMP_DIR=""

cleanup() {
    if [[ -n "${TMP_DIR}" && -d "${TMP_DIR}" ]]; then
        rm -rf "${TMP_DIR}"
    fi
}
trap cleanup EXIT

test_binaries() {
    local binary

    for binary in firecracker jailer snapshot-editor cpu-template-helper rebase-snap seccompiler-bin; do
        if ! command -v "${binary}" >/dev/null 2>&1; then
            printf 'FAIL: binary not found: %s\n' "${binary}" >&2
            return 1
        fi
    done

    printf 'PASS: shipped binaries present\n'
}

test_version() {
    local output first rc expected="Firecracker v${EXPECTED_VERSION}"

    if output="$(firecracker --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: firecracker --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    first="${output%%$'\n'*}"

    if [[ "${first}" != "${expected}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${first}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${first}"
}

test_tool_versions() {
    local binary output rc version_re

    version_re="${EXPECTED_VERSION//./\\.}"

    for binary in jailer snapshot-editor cpu-template-helper rebase-snap seccompiler-bin; do
        if output="$("${binary}" --version 2>&1)"; then
            :
        else
            rc=$?
            printf 'FAIL: %s --version exited %s: %s\n' \
                "${binary}" "${rc}" "${output}" >&2
            return 1
        fi

        if [[ ! "${output}" =~ (^|[^0-9.])v${version_re}([^0-9.]|$) ]]; then
            printf 'FAIL: %s --version did not report exact version %s: %s\n' \
                "${binary}" "${EXPECTED_VERSION}" "${output}" >&2
            return 1
        fi

        printf 'PASS: %s --version reported %s\n' "${binary}" "${EXPECTED_VERSION}"
    done
}

test_firecracker_help() {
    local output rc option

    if output="$(firecracker --help 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: firecracker --help exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"Firecracker v${EXPECTED_VERSION}"* ]]; then
        printf 'FAIL: firecracker --help missing expected version: %s\n' \
            "${output}" >&2
        return 1
    fi

    for option in --api-sock --version; do
        if [[ "${output}" != *"${option}"* ]]; then
            printf 'FAIL: firecracker --help missing VMM option %s: %s\n' \
                "${option}" "${output}" >&2
            return 1
        fi
    done

    printf 'PASS: firecracker VMM CLI help\n'
}

test_seccomp_compile() {
    local arch input output rc output_cmd

    arch="$(uname -m)"
    case "${arch}" in
        x86_64|aarch64) ;;
        *)
            printf 'FAIL: unsupported architecture: %s\n' "${arch}" >&2
            return 1
            ;;
    esac

    TMP_DIR="$(mktemp -d)"
    input="${TMP_DIR}/filter.json"
    output="${TMP_DIR}/filter.bpf"

    printf '%s\n' '{"vmm":{"default_action":"trap","filter_action":"allow","filter":[{"syscall":"exit_group"}]}}' > "${input}"

    if output_cmd="$(seccompiler-bin --target-arch "${arch}" --input-file "${input}" --output-file "${output}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: seccompiler-bin exited %s: %s\n' \
            "${rc}" "${output_cmd}" >&2
        return 1
    fi

    if [[ ! -s "${output}" ]]; then
        printf 'FAIL: seccompiler-bin did not produce a non-empty filter at %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: seccompiler compiled filter for %s (%s bytes)\n' \
        "${arch}" "$(wc -c < "${output}")"
}

main() {
    local failures=0

    if ! test_binaries; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_tool_versions; then
        failures=$((failures + 1))
    fi
    if ! test_firecracker_help; then
        failures=$((failures + 1))
    fi
    if ! test_seccomp_compile; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
