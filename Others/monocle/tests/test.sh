#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

RSCRIPT="Rscript"
PKG="monocle"

test_runtime_present() {
    if ! command -v "${RSCRIPT}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${RSCRIPT}" >&2
        return 1
    fi
    printf 'PASS: R runtime present: %s\n' "$(command -v "${RSCRIPT}")"
}

test_version() {
    local output rc

    if ! output="$("${RSCRIPT}" -e "cat(as.character(packageVersion(\"${PKG}\")))" 2>&1)"; then
        rc=$?
        printf 'FAIL: packageVersion("%s") exited %s: %s\n' "${PKG}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact %s version: %s\n' "${PKG}" "${output}"
}

test_core_workflow() {
    local output rc

    if output="$("${RSCRIPT}" - 2>&1 <<'EOF'
suppressPackageStartupMessages(library(monocle))
suppressPackageStartupMessages(library(HSMMSingleCell))

cds <- load_HSMM()
stopifnot(methods::is(cds, "CellDataSet"))

data("HSMM_expr_matrix", package = "HSMMSingleCell")
data("HSMM_gene_annotation", package = "HSMMSingleCell")
data("HSMM_sample_sheet", package = "HSMMSingleCell")
raw <- as.matrix(HSMM_expr_matrix)

stopifnot(identical(dim(exprs(cds)), dim(raw)))
stopifnot(identical(dimnames(exprs(cds)), dimnames(raw)))
stopifnot(nrow(raw) == nrow(HSMM_gene_annotation))
stopifnot(ncol(raw) == nrow(HSMM_sample_sheet))

sf <- pData(cds)$Size_Factor
stopifnot(length(sf) == ncol(raw))
stopifnot(all(is.finite(sf)))
stopifnot(all(sf > 0))

cds <- detectGenes(cds, min_expr = 0.1)
row_expected <- as.numeric(rowSums(raw > 0.1))
col_expected <- as.numeric(colSums(raw > 0.1))
stopifnot(isTRUE(all.equal(as.numeric(fData(cds)$num_cells_expressed),
                           row_expected, tolerance = 0)))
stopifnot(isTRUE(all.equal(as.numeric(pData(cds)$num_genes_expressed),
                           col_expected, tolerance = 0)))

ordering_genes <- rownames(fData(cds))[fData(cds)$num_cells_expressed >= 50]
stopifnot(length(ordering_genes) > 0)
stopifnot(length(ordering_genes) < nrow(raw))
cds <- setOrderingFilter(cds, ordering_genes)
flag <- as.logical(fData(cds)$use_for_ordering)
stopifnot(length(flag) == nrow(raw))
stopifnot(sum(flag) == length(ordering_genes))
stopifnot(identical(flag, rownames(fData(cds)) %in% ordering_genes))

cat(sprintf("CORE_OK: dim=%dx%d ordering_genes=%d\n",
            nrow(cds), ncol(cds), length(ordering_genes)))
EOF
)"; then
        :
    else
        rc=$?
        printf 'FAIL: monocle core workflow exited %s:\n%s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -q '^CORE_OK:' <<<"${output}"; then
        printf 'FAIL: monocle core workflow did not complete successfully:\n%s\n' \
            "${output}" >&2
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
    if ! test_core_workflow; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
