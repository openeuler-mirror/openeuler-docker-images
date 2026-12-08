#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

RSCRIPT="Rscript"
PKG="methylKit"

test_runtime_present() {
    if ! command -v "${RSCRIPT}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${RSCRIPT}" >&2
        return 1
    fi
    printf 'PASS: R runtime present: %s\n' "${RSCRIPT}"
}

test_version() {
    local out rc

    if ! out="$("${RSCRIPT}" -e "cat(as.character(packageVersion(\"${PKG}\")))" 2>&1)"; then
        rc=$?
        printf 'FAIL: packageVersion("%s") exited %s: %s\n' "${PKG}" "${rc}" "${out}" >&2
        return 1
    fi

    if [[ "${out}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${out}" >&2
        return 1
    fi

    printf 'PASS: exact %s version: %s\n' "${PKG}" "${out}"
}

test_datasim_and_percent_methylation() {
    local out rc

    if ! out="$("${RSCRIPT}" -e '
        suppressPackageStartupMessages(library(methylKit))
        set.seed(42)
        mb <- dataSim(replicates = 4, sites = 200, treatment = c(1, 1, 0, 0),
                      percentage = 10, effect = 25)
        stopifnot(methods::is(mb, "methylBase"))
        stopifnot(nrow(getData(mb)) == 200)
        pm <- percMethylation(mb)
        stopifnot(identical(dim(pm), c(200L, 4L)))
        stopifnot(all(pm >= 0 & pm <= 100))
        cat("datasim-ok")
    ' 2>&1)"; then
        rc=$?
        printf 'FAIL: dataSim/percMethylation check exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi

    if [[ "${out}" != "datasim-ok" ]]; then
        printf 'FAIL: dataSim/percMethylation result mismatch: expected=<datasim-ok> actual=<%s>\n' \
            "${out}" >&2
        return 1
    fi

    printf 'PASS: dataSim and percMethylation\n'
}

main() {
    local failures=0

    if ! test_runtime_present; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_datasim_and_percent_methylation; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
