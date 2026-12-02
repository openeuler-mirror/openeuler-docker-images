#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Functional test for the opencloudos (nettrace) image.
#
# This image packages "nettrace", the eBPF-based network packet tracing and
# diagnosis tool from the OpenCloudOS/nettrace upstream project. The image tag
# "9.6" is OpenCloudOS version naming and does NOT correspond to the packaged
# nettrace package version, so there is no in-image version string that can be
# exactly compared against EXPECTED_VERSION. nettrace's own version (e.g.
# "1.2.11.tl3") is verified by the pipeline against the upstream tag/artifact
# evidence. Inside the image we therefore only assert real functional behaviour
# of the nettrace binary, without a semantic-version comparison to
# EXPECTED_VERSION.
#
# nettrace is a privileged eBPF tool: its packet tracing / diagnosis modes
# require CAP_BPF, root, debugfs and host kernel BTF, none of which are
# available in the non-privileged CI container. The deterministic, unprivileged
# functional surface is therefore --version (real version output), --help (real
# CLI surface) and argument validation.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

NETTRACE_BIN="/usr/local/bin/nettrace"

test_version_output() {
    local out first token
    if [ ! -x "${NETTRACE_BIN}" ]; then
        printf 'FAIL: nettrace binary not executable at %s\n' "${NETTRACE_BIN}"
        return 1
    fi
    out="$("${NETTRACE_BIN}" --version 2>&1 || true)"
    first="${out%%$'\n'*}"
    case "${first}" in
        "version: "*) ;;
        *)
            printf 'FAIL: unexpected nettrace --version output: <%s>\n' "${first}"
            return 1
            ;;
    esac
    token="${first#version: }"
    token="${token%% *}"
    if [ -z "${token}" ]; then
        printf 'FAIL: nettrace --version printed an empty version token\n'
        return 1
    fi
    printf 'PASS: nettrace --version prints version %s\n' "${token}"
}

test_help_output() {
    local out
    out="$("${NETTRACE_BIN}" --help 2>&1 || true)"
    if ! printf '%s' "${out}" | grep -q 'a tool to trace skb in kernel and diagnose network problem'; then
        printf 'FAIL: nettrace --help missing the summary line\n'
        return 1
    fi
    if ! printf '%s' "${out}" | grep -q -- '-p, --proto'; then
        printf 'FAIL: nettrace --help missing the -p/--proto filter option\n'
        return 1
    fi
    if ! printf '%s' "${out}" | grep -q -- '-V, --version'; then
        printf 'FAIL: nettrace --help missing the -V/--version option\n'
        return 1
    fi
    printf 'PASS: nettrace --help prints the usage summary and filter options\n'
}

test_rejects_invalid_option() {
    local out rc
    out="$("${NETTRACE_BIN}" --this-option-does-not-exist 2>&1)"
    rc=$?
    if [ "${rc}" -eq 0 ]; then
        printf 'FAIL: nettrace accepted an unknown option (exit 0)\n'
        return 1
    fi
    if ! printf '%s' "${out}" | grep -q 'unrecognized option'; then
        printf 'FAIL: nettrace invalid-option diagnostic missing: <%s>\n' "${out}"
        return 1
    fi
    printf 'PASS: nettrace rejects an unknown option with a diagnostic\n'
}

main() {
    local failures=0

    test_version_output        || failures=$((failures + 1))
    test_help_output           || failures=$((failures + 1))
    test_rejects_invalid_option || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"