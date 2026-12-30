#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="SVseq2_${EXPECTED_VERSION}"
ALIAS="SVseq2"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

ensure_work_dir() {
    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)"
    fi
}

# Upstream SVseq2 version 2 ships no version flag or version metadata; the
# release version is checked externally against the SourceForge archive.
# This test verifies the installed binaries and both calling modes.

test_binary() {
    local binary_path alias_path

    if ! binary_path="$(command -v "${BINARY}" 2>/dev/null)"; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi
    if ! alias_path="$(command -v "${ALIAS}" 2>/dev/null)"; then
        printf 'FAIL: binary alias not found: %s\n' "${ALIAS}" >&2
        return 1
    fi
    if [[ ! "${binary_path}" -ef "${alias_path}" ]]; then
        printf 'FAIL: alias %s resolves to %s, expected same file as %s (%s)\n' \
            "${ALIAS}" "${alias_path}" "${BINARY}" "${binary_path}" >&2
        return 1
    fi
    printf 'PASS: %s and %s resolve to the same executable\n' "${BINARY}" "${ALIAS}"
}

test_usage() {
    local output rc

    output="$(timeout 60s "${BINARY}" 2>&1)"
    rc=$?
    if [[ ${rc} -eq 124 ]]; then
        printf 'FAIL: usage invocation timed out\n' >&2
        return 1
    fi
    if [[ ${rc} -ne 1 ]]; then
        printf 'FAIL: expected usage exit status 1, got %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${output}" | grep -Fq -- '-insertion'; then
        printf 'FAIL: usage banner missing insertion mode: %s\n' "${output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${output}" | grep -Fq -- '-r reference'; then
        printf 'FAIL: usage banner missing deletion mode: %s\n' "${output}" >&2
        return 1
    fi
    printf 'PASS: usage banner describes deletion and insertion modes\n'
}

test_deletion_call() {
    local output rc dir

    ensure_work_dir
    dir="${WORK_DIR}/deletion"
    mkdir -p "${dir}"

    awk 'BEGIN {
        n = 2000;
        b = "ACGT";
        x = 42;
        seq = "";
        for (i = 0; i < n; i++) {
            x = (16807 * x) % 2147483647;
            idx = int(x * 4 / 2147483647);
            seq = seq substr(b, idx + 1, 1);
        }
        print ">chr1";
        for (i = 1; i <= n; i += 60) print substr(seq, i, 60);
    }' > "${dir}/ref.fa"

    printf '%s' 'H4sIBAAAAAAA/wYAQkMCAFwAc3L0ZdRlYGBw8HDhDPOzMtQz4Az2t0rOzy9KycxLLEnlcggO5Az2s0rOKDLk9PGzMjIwMOBiBGpgBWKQIMMFdgYGAJChOMxGAAAAH4sIBAAAAAAA/wYAQkMCAIEAO8IAAVksDAxsNp5CTAzJDClQsQpWCJ2ck1lgyJAAVPGEkYFBQqhRQ8PJUcKpxaNJRULRyamppUXJxaXRyaXJpUlDRUOxpUVI0KPFqUXFBUi0OCo1adABHCHSH0bDxB/Gw8QfJoPcHwA0Nu2FIAMAAB+LCAQAAAAAAP8GAEJDAgAbAAMAAAAAAAAAAAA=' | base64 -d > "${dir}/test.bam"
    printf '%s' 'QkFJAQEAAAACAAAASRIAAAEAAAAAAF0AAAAAAAAA+wAAAAAASpIAAAIAAAAAAF0AAAAAAAAA+wAAAAAABAAAAAAAAAAAAAAAAAAAAAEAAAAAAF0AAAAAAAAAAAAAAAAA' | base64 -d > "${dir}/test.bam.bai"

    if [[ ! -s "${dir}/ref.fa" || ! -s "${dir}/test.bam" || ! -s "${dir}/test.bam.bai" ]]; then
        printf 'FAIL: could not create synthetic deletion input fixture\n' >&2
        return 1
    fi

    output="$(timeout 60s "${ALIAS}" -r "${dir}/ref.fa" -b "${dir}/test.bam" -c chr1 --o "${dir}/result.txt" 2>&1)"
    rc=$?
    if [[ ${rc} -eq 124 ]]; then
        printf 'FAIL: SVseq2 deletion calling timed out\n' >&2
        return 1
    fi
    if [[ ${rc} -ne 0 ]]; then
        printf 'FAIL: SVseq2 deletion calling exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${dir}/result.txt" ]]; then
        printf 'FAIL: SVseq2 result file missing or empty\n' >&2
        return 1
    fi

    if ! awk '
        $1 == "range" && $2 == "chr1" &&
        $3 == 1198 && $4 == 1200 &&
        $5 == 1349 && $6 == 1351 {
            found = 1
        }
        END { exit !found }
    ' "${dir}/result.txt"; then
        printf 'FAIL: no expected deletion range in result output\n' >&2
        cat "${dir}/result.txt" >&2
        return 1
    fi

    printf 'PASS: SVseq2 called synthetic 150 bp deletion on chr1\n'
}

test_insertion_call() {
    local output rc dir

    ensure_work_dir
    dir="${WORK_DIR}/insertion"
    mkdir -p "${dir}"

    printf '%s' 'H4sIBAAAAAAA/wYAQkMCAFwAc3L0ZdRlYGBw8HDhDPOzMtQz4Az2t0rOzy9KycxLLEnlcggO5Az2s0rOKDLk9PGzMjIwMOBiBGpgBWKQIMMFdgYGAJChOMxGAAAAH4sIBAAAAAAA/wYAQkMCAEYA+8oAAS+YGRjYbDyFmBmCGZqgYndYIXRmXnFmOsMTRgaGBBYGMC1IKdAYcAAAAzYXW/kAAAAfiwgEAAAAAAD/BgBCQwIAGwADAAAAAAAAAAAA' | base64 -d > "${dir}/ins.bam"
    printf '%s' 'QkFJAQEAAAACAAAASRIAAAEAAAAAAF0AAAAAAAAAwAAAAAAASpIAAAIAAAAAAF0AAAAAAAAAwAAAAAAAAQAAAAAAAAAAAAAAAAAAAAEAAAAAAF0AAAAAAAAAAAAAAAAA' | base64 -d > "${dir}/ins.bam.bai"

    if [[ ! -s "${dir}/ins.bam" || ! -s "${dir}/ins.bam.bai" ]]; then
        printf 'FAIL: could not create synthetic insertion input fixture\n' >&2
        return 1
    fi

    output="$(timeout 60s "${BINARY}" -insertion -b "${dir}/ins.bam" -c chr1 --o "${dir}/ins_result.txt" 2>&1)"
    rc=$?
    if [[ ${rc} -eq 124 ]]; then
        printf 'FAIL: SVseq2 insertion calling timed out\n' >&2
        return 1
    fi
    if [[ ${rc} -ne 0 ]]; then
        printf 'FAIL: SVseq2 insertion calling exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! printf '%s\n' "${output}" | grep -Fq 'working for insertions'; then
        printf 'FAIL: SVseq2 did not enter insertion mode: %s\n' "${output}" >&2
        return 1
    fi
    if [[ ! -s "${dir}/ins_result.txt" ]]; then
        printf 'FAIL: SVseq2 insertion result file missing or empty\n' >&2
        return 1
    fi
    if ! grep -Fq '##################################' "${dir}/ins_result.txt"; then
        printf 'FAIL: SVseq2 insertion result file missing expected record delimiter\n' >&2
        cat "${dir}/ins_result.txt" >&2
        return 1
    fi

    printf 'PASS: SVseq2 ran insertion mode and wrote result output\n'
}

main() {
    local failures=0

    test_binary || failures=$((failures + 1))
    test_usage || failures=$((failures + 1))
    test_deletion_call || failures=$((failures + 1))
    test_insertion_call || failures=$((failures + 1))

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
