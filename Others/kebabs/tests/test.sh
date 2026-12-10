#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

RSCRIPT="Rscript"

test_runtime_present() {
    if ! command -v "${RSCRIPT}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${RSCRIPT}" >&2
        return 1
    fi
    printf 'PASS: R runtime present: %s\n' "${RSCRIPT}"
}

test_version() {
    local output rc

    if ! output="$("${RSCRIPT}" -e 'cat(as.character(packageVersion("kebabs")))' 2>&1)"; then
        rc=$?
        printf 'FAIL: packageVersion("kebabs") exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: kebabs version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact kebabs version: %s\n' "${output}"
}

test_spectrum_kernel_matrix() {
    local output rc expected="13,6,6,3"

    # Spectrum kernel with k=2 and normalized=FALSE reports the dot product of
    # k-mer count vectors. For s1=ACGTACGT (AC:2 CG:2 GT:2 TA:1) and
    # s2=ACGT (AC:1 CG:1 GT:1): K11=13, K12=K21=6, K22=3.
    if ! output="$("${RSCRIPT}" -e '
        seqs <- Biostrings::DNAStringSet(c(s1 = "ACGTACGT", s2 = "ACGT"))
        kern <- kebabs::spectrumKernel(k = 2, normalized = FALSE)
        km <- kebabs::getKernelMatrix(kern, seqs)
        cat(km[1, 1], km[1, 2], km[2, 1], km[2, 2], sep = ",")
    ' 2>&1)"; then
        rc=$?
        printf 'FAIL: spectrum kernel matrix command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: kernel matrix mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: spectrum kernel matrix values: %s\n' "${output}"
}

main() {
    local failures=0

    if ! test_runtime_present; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_spectrum_kernel_matrix; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
