#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

RSCRIPT="Rscript"
PKG="DNAcopy"

test_runtime_present() {
    if ! command -v "${RSCRIPT}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${RSCRIPT}" >&2
        return 1
    fi
    printf 'PASS: R runtime present: %s\n' "${RSCRIPT}"
}

test_version() {
    local out rc

    if out="$("${RSCRIPT}" -e "cat(as.character(packageVersion(\"${PKG}\")))" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: packageVersion("%s") exited %s: %s\n' \
            "${PKG}" "${rc}" "${out}" >&2
        return 1
    fi

    if [[ "${out}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${out}" >&2
        return 1
    fi

    printf 'PASS: exact %s version: %s\n' "${PKG}" "${out}"
}

test_segmentation() {
    local out rc

    if out="$("${RSCRIPT}" - 2>&1 <<'EOF'
suppressPackageStartupMessages(library(DNAcopy))
set.seed(123)
n <- 200L
chrom <- rep(1L, n)
maploc <- seq_len(n)
logratio <- c(rnorm(n / 2, 0, 0.15), rnorm(n / 2, 1, 0.15))
cn <- CNA(logratio, chrom, maploc, data.type = "logratio", sampleid = "sample1")
stopifnot(inherits(cn, "CNA"))
stopifnot(ncol(cn) == 3L)
stopifnot(nrow(cn) == n)
sm <- suppressWarnings(smooth.CNA(cn))
stopifnot(inherits(sm, "CNA"))
seg <- suppressWarnings(segment(sm, alpha = 0.01, nperm = 1000, min.width = 2, verbose = 0))
stopifnot(inherits(seg, "DNAcopy"))
o <- seg$output
req <- c("ID", "chrom", "loc.start", "loc.end", "num.mark", "seg.mean")
stopifnot(identical(names(o), req))
stopifnot(nrow(o) >= 2L)
stopifnot(all(is.finite(o$seg.mean)))
stopifnot(all(o$num.mark >= 2))
stopifnot(o$loc.start[1] == 1)
stopifnot(o$loc.end[nrow(o)] == n)
stopifnot(abs(o$seg.mean[1]) < 0.5)
stopifnot(abs(o$seg.mean[nrow(o)] - 1) < 0.5)
cat("segment-ok")
EOF
)"; then
        :
    else
        rc=$?
        printf 'FAIL: segmentation check exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi

    if [[ "${out}" != "segment-ok" ]]; then
        printf 'FAIL: segmentation result mismatch: expected=<segment-ok> actual=<%s>\n' \
            "${out}" >&2
        return 1
    fi

    printf 'PASS: CNA construction, smoothing and CBS segmentation\n'
}

main() {
    local failures=0

    if ! test_runtime_present; then
        failures=$((failures + 1))
    fi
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
