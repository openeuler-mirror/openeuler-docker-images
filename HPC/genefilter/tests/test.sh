#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

cleanup() {
    :
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v Rscript >/dev/null 2>&1; then
        printf 'FAIL: Rscript binary not found on PATH\n' >&2
        return 1
    fi

    if output="$(Rscript -e 'cat(as.character(packageVersion("genefilter")))' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact genefilter package version: %s\n' "${output}"
}

test_row_sds() {
    local output rc

    if output="$(Rscript - 2>&1 <<'EOF'
suppressPackageStartupMessages(library(genefilter))
m <- matrix(c(1, 2, 3, 10, 10, 10), nrow = 2, byrow = TRUE)
sds <- as.numeric(rowSds(m))
if (!identical(sds, c(1, 0))) {
    stop(sprintf('unexpected rowSds: %s', paste(sds, collapse = ',')))
}
cat('ROW_SDS_OK\n')
EOF
)"; then
        :
    else
        rc=$?
        printf 'FAIL: rowSds check exited %s:\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -qx 'ROW_SDS_OK' <<<"${output}"; then
        printf 'FAIL: rowSds check did not produce expected marker:\n%s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: rowSds returned exact row standard deviations\n'
}

test_genefilter_filtering() {
    local output rc

    if output="$(Rscript - 2>&1 <<'EOF'
suppressPackageStartupMessages(library(genefilter))
m <- matrix(c(5, 6, 7, 1, 5, 6, 1, 2, 6), nrow = 3, byrow = TRUE)
res <- as.logical(genefilter(m, filterfun(kOverA(2, 4))))
if (!identical(res, c(TRUE, TRUE, FALSE))) {
    stop(sprintf('unexpected genefilter result: %s',
                 paste(res, collapse = ',')))
}
if (!isTRUE(kOverA(2, 4)(c(1, 5, 6)))) {
    stop('kOverA(2, 4) did not accept two values above 4')
}
cat('GENEFILTER_OK\n')
EOF
)"; then
        :
    else
        rc=$?
        printf 'FAIL: genefilter filtering check exited %s:\n%s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -qx 'GENEFILTER_OK' <<<"${output}"; then
        printf 'FAIL: genefilter filtering check did not produce expected marker:\n%s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: genefilter selected rows using kOverA/filterfun\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_row_sds; then
        failures=$((failures + 1))
    fi
    if ! test_genefilter_filtering; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
