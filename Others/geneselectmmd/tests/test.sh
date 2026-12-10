#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

RSCRIPT="Rscript"
PKG="GeneSelectMMD"

test_runtime_present() {
    if ! command -v "${RSCRIPT}" >/dev/null 2>&1; then
        printf 'FAIL: runtime binary not found: %s\n' "${RSCRIPT}" >&2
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

test_core_function() {
    local output rc

    if output="$("${RSCRIPT}" - 2>&1 <<'EOF'
suppressPackageStartupMessages({
    library(Biobase)
    library(GeneSelectMMD)
})
set.seed(1)
ngenes <- 30
nsubjects <- 12
mat <- matrix(
    rnorm(ngenes * nsubjects, mean = 6, sd = 1),
    nrow = ngenes,
    dimnames = list(paste0("g", seq_len(ngenes)), paste0("s", seq_len(nsubjects)))
)
memSubjects <- rep(c(0, 1), each = nsubjects / 2)
mat[1:10, memSubjects == 1] <- mat[1:10, memSubjects == 1] + 2
es <- ExpressionSet(assayData = mat)
res <- suppressWarnings(gsMMD(
    es, memSubjects,
    transformFlag = FALSE, scaleFlag = TRUE, quiet = TRUE, ITMAX = 20
))
stopifnot(is.list(res))
stopifnot(length(res$para) == 18)
stopifnot(all(is.finite(res$para)))
stopifnot(any(res$para != 0))
stopifnot(length(res$memGenes) == ngenes)
stopifnot(length(res$memGenes2) == ngenes)
stopifnot(all(res$memGenes2 %in% c(0, 1)))
selected <- sum(res$memGenes2)
stopifnot(selected > 0)
stopifnot(selected < ngenes)
stopifnot(mean(res$memGenes2[1:10]) > mean(res$memGenes2[11:30]))
rates <- errRates(res)
stopifnot(length(rates) == 4)
stopifnot(identical(names(rates), c("FDR", "FNDR", "FPR", "FNR")))
stopifnot(all(is.finite(rates)))
stopifnot(all(rates >= 0 & rates <= 1))
cat("CORE_OK: gsMMD para=18 genes=", ngenes,
    " selected=", selected,
    " signalMean=", mean(res$memGenes2[1:10]),
    " backgroundMean=", mean(res$memGenes2[11:30]),
    " rates=", paste(names(rates), collapse = ","), "\n", sep = "")
EOF
)"; then
        :
    else
        rc=$?
        printf 'FAIL: core function exited %s:\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -q '^CORE_OK:' <<<"${output}"; then
        printf 'FAIL: core function did not complete successfully:\n%s\n' "${output}" >&2
        return 1
    fi

    printf '%s\n' "${output}"
}

main() {
    local failures=0

    if ! test_runtime_present; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
