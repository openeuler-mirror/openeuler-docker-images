#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_binary() {
    if ! command -v R >/dev/null 2>&1; then
        printf 'FAIL: R binary not found on PATH\n' >&2
        return 1
    fi
    if ! command -v Rscript >/dev/null 2>&1; then
        printf 'FAIL: Rscript binary not found on PATH\n' >&2
        return 1
    fi
    printf 'PASS: R and Rscript available\n'
}

test_version() {
    local output rc

    if output="$(Rscript -e 'cat(as.character(packageVersion("qpgraph")))' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version query exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact qpgraph package version: %s\n' "${output}"
}

test_core_function() {
    local output rc

    if output="$(Rscript - 2>&1 <<'EOF'
suppressMessages(suppressWarnings(library(qpgraph)))
set.seed(123)
nVar <- 20
nObs <- 60
A <- qpRndGraph(p = nVar, d = 4)
Sigma <- qpG2Sigma(A, rho = 0.5)
L <- chol(as.matrix(Sigma))
X <- matrix(rnorm(nObs * nVar), nObs, nVar) %*% L
nrr <- qpNrr(X, long.dim.are.variables = FALSE, verbose = FALSE)
qpg <- qpGraph(nrr, epsilon = 0.5)
edge_count <- graph::numEdges(qpg@g)
if (edge_count < 1) {
    stop("qpGraph returned a graph with no edges")
}
pac <- qpPAC(X, g = qpg, long.dim.are.variables = FALSE, verbose = FALSE)
Rmat <- as.matrix(pac$R)
Pmat <- as.matrix(pac$P)
if (!is.matrix(Rmat) || !is.matrix(Pmat)) {
    stop("qpPAC did not return R and P matrices")
}
if (nrow(Rmat) != nVar || ncol(Rmat) != nVar) {
    stop(sprintf("expected %dx%d partial correlation matrix, got %dx%d",
                 nVar, nVar, nrow(Rmat), ncol(Rmat)))
}
if (!all(is.finite(Rmat))) {
    stop("partial correlation estimates contain non-finite values")
}
if (!isTRUE(all.equal(Rmat, t(Rmat), check.attributes = FALSE))) {
    stop("partial correlation matrix is not symmetric")
}
if (any(abs(Rmat) > 1 + 1e-8)) {
    stop("partial correlations outside the valid [-1, 1] range")
}
offdiag <- Rmat[row(Rmat) != col(Rmat)]
if (!any(abs(offdiag) > 1e-6)) {
    stop("all off-diagonal partial correlations are zero")
}
pvals <- Pmat[is.finite(Pmat)]
if (length(pvals) < 1) {
    stop("qpPAC returned no finite p-values")
}
if (any(pvals < 0 | pvals > 1)) {
    stop("p-values outside the valid [0, 1] range")
}
cat(sprintf("CORE_OK: %d edges, non-zero off-diagonal partial correlations, %d finite valid P values for %d variables\n",
            edge_count, length(pvals), nVar))
EOF
)"; then
        :
    else
        rc=$?
        printf 'FAIL: core function exited %s:\n%s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -q 'CORE_OK' <<<"${output}"; then
        printf 'FAIL: core function did not complete successfully:\n%s\n' \
            "${output}" >&2
        return 1
    fi

    printf '%s\n' "${output}"
    printf 'PASS: qpRndGraph/qpG2Sigma/qpNrr/qpGraph/qpPAC pipeline produced finite symmetric partial correlation matrices\n'
}

main() {
    local failures=0

    if ! test_binary; then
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
