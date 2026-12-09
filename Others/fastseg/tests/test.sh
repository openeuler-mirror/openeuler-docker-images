#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

R_BIN="Rscript"
PKG="fastseg"

run_r() {
    local expr="$1"
    "${R_BIN}" --vanilla -e "${expr}" </dev/null
}

test_version() {
    local output rc

    if ! command -v "${R_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: R runtime not found: %s\n' "${R_BIN}" >&2
        return 1
    fi

    if output="$(run_r 'cat(as.character(packageVersion("fastseg")))' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: reading %s version exited %s: %s\n' \
            "${PKG}" "${rc}" "${output}" >&2
        return 1
    fi

    output="$(printf '%s' "${output}" | tr -d '[:space:]')"

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_segmentation() {
    local output rc

    if output="$(run_r '
suppressPackageStartupMessages(library(fastseg))
suppressPackageStartupMessages(library(GenomicRanges))
x <- c(rep(0, 100), rep(5, 100))
res <- fastseg(x, alpha = 1, segMedianT = c(1, -1), minSeg = 10, eps = 0)
means <- as.numeric(mcols(res)$seg.mean)
starts <- as.integer(start(res))
ends <- as.integer(end(res))
if (length(res) != 2L) {
    cat(sprintf("FAIL: expected 2 segments, got %d\n", length(res)))
    quit(status = 1)
}
if (starts[1] != 1L || ends[length(ends)] != 200L) {
    cat(sprintf("FAIL: segments do not span 1..200: %s\n",
        paste(sprintf("%d-%d", starts, ends), collapse = ",")))
    quit(status = 1)
}
if (starts[2] != ends[1] + 1L) {
    cat("FAIL: segments are not contiguous\n")
    quit(status = 1)
}
if (!(max(means) > 4.0 && min(means) < 1.0)) {
    cat(sprintf("FAIL: expected a low and a high segment, got means %s\n",
        paste(signif(means, 4), collapse = ",")))
    quit(status = 1)
}
if (abs(max(means) - 5) > 0.2 || abs(min(means)) > 0.2) {
    cat(sprintf("FAIL: segment means out of tolerance: %s\n",
        paste(signif(means, 4), collapse = ",")))
    quit(status = 1)
}
cat(sprintf("CORE_OK segments=%d means=%s\n", length(res),
    paste(signif(means, 4), collapse = ",")))
' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: fastseg segmentation exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"CORE_OK segments=2"* ]]; then
        printf 'FAIL: unexpected segmentation result: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: core segmentation: %s\n' "${output}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_segmentation; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
