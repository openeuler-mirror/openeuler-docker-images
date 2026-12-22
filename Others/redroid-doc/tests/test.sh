#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

DOC_DIR="/usr/share/doc/redroid-doc"
DEBUG_BIN="redroid-debug"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_documentation_bundle() {
    local readme="${DOC_DIR}/README.md"
    local content

    if [[ ! -f "${readme}" ]]; then
        printf 'FAIL: documentation README missing: %s\n' "${readme}" >&2
        return 1
    fi

    content="$(<"${readme}")"
    if [[ "${content}" != *"## Getting Started"* ]]; then
        printf 'FAIL: README does not contain upstream Getting Started section\n' >&2
        return 1
    fi
    if [[ "${content}" != *"redroid"* ]]; then
        printf 'FAIL: README does not describe redroid\n' >&2
        return 1
    fi

    if [[ ! -s "${DOC_DIR}/deploy/kubernetes/base/sts.yaml" ]]; then
        printf 'FAIL: kubernetes deployment manifest missing or empty\n' >&2
        return 1
    fi
    if [[ ! -s "${DOC_DIR}/android-builder-docker/Dockerfile" ]]; then
        printf 'FAIL: android-builder-docker Dockerfile missing or empty\n' >&2
        return 1
    fi
    if [[ ! -x "${DOC_DIR}/debug.sh" ]]; then
        printf 'FAIL: debug helper script is not executable: %s\n' \
            "${DOC_DIR}/debug.sh" >&2
        return 1
    fi

    printf 'PASS: documentation bundle and helper script are present\n'
}

test_debug_helper_usage() {
    local output rc
    local expected_usage=$'\nUSAGE: redroid-debug [container] [-h]\n\nwhere:\ncontainer: container id or container name'

    if output="$("${DEBUG_BIN}" -h 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: redroid-debug -h exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected_usage}" ]]; then
        printf 'FAIL: redroid-debug usage mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_usage}" "${output}" >&2
        return 1
    fi

    printf 'PASS: redroid-debug prints exact upstream usage\n'
}

test_debug_helper_collection() {
    local output rc
    local collection_dir=""
    local candidate
    local uname_text
    local kernel_release

    WORK_DIR="$(mktemp -d)"

    if output="$(TMPDIR="${WORK_DIR}" "${DEBUG_BIN}" dummy-container 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: redroid-debug collection exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"Collecting, please wait..."* ]]; then
        printf 'FAIL: redroid-debug did not report collection start: %s\n' \
            "${output}" >&2
        return 1
    fi

    for candidate in "${WORK_DIR}"/redroid-debug.*; do
        if [[ -d "${candidate}" ]]; then
            collection_dir="${candidate}"
            break
        fi
    done

    if [[ -z "${collection_dir}" ]]; then
        printf 'FAIL: redroid-debug did not create a collection directory under %s\n' \
            "${WORK_DIR}" >&2
        return 1
    fi

    if [[ ! -s "${collection_dir}/uname.txt" ]]; then
        printf 'FAIL: collection is missing uname.txt\n' >&2
        return 1
    fi

    kernel_release="$(uname -r)"
    uname_text="$(<"${collection_dir}/uname.txt")"
    if [[ "${uname_text}" != *"${kernel_release}"* ]]; then
        printf 'FAIL: collected uname.txt does not contain kernel release %s: %s\n' \
            "${kernel_release}" "${uname_text}" >&2
        return 1
    fi

    if [[ ! -f "${collection_dir}/drivers.txt" ]]; then
        printf 'FAIL: collection is missing drivers.txt\n' >&2
        return 1
    fi

    printf 'PASS: redroid-debug collects host diagnostics into its output directory\n'
}

main() {
    local failures=0

    if ! test_documentation_bundle; then
        failures=$((failures + 1))
    fi
    if ! test_debug_helper_usage; then
        failures=$((failures + 1))
    fi
    if ! test_debug_helper_collection; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
