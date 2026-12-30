#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_package_version() {
    local output rc

    if ! command -v Rscript >/dev/null 2>&1; then
        printf 'FAIL: Rscript not found in runtime image\n' >&2
        return 1
    fi

    if output="$(Rscript --vanilla -e 'cat(as.character(packageVersion("maigesPack")))' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: maigesPack version query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: maigesPack version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact maigesPack version: %s\n' "${output}"
}

test_core_microarray_functions() {
    local rc output
    local r_code

    if ! command -v Rscript >/dev/null 2>&1; then
        printf 'FAIL: Rscript not found in runtime image\n' >&2
        return 1
    fi

    r_code='suppressPackageStartupMessages(library(maigesPack)); data(gastro, package="maigesPack"); stopifnot(exists("gastro.raw"), exists("gastro.norm")); a_norm <- calcA(gastro.norm); w_norm <- calcW(gastro.norm); stopifnot(is.matrix(a_norm), is.matrix(w_norm), identical(dim(a_norm), dim(gastro.norm@W)), identical(dim(w_norm), dim(gastro.norm@W)), isTRUE(all.equal(a_norm, gastro.norm@A)), isTRUE(all.equal(w_norm, gastro.norm@W))); rg <- as(gastro.raw, "RGList"); a_raw <- calcA(gastro.raw, bkgSub="none"); stopifnot(is.matrix(a_raw), identical(dim(a_raw), dim(rg$R)), isTRUE(all.equal(a_raw, (log2(rg$R)+log2(rg$G))/2, check.attributes=FALSE)), sum(is.finite(a_raw)) > 0); w_raw <- calcW(gastro.raw, bkgSub="none"); idx <- (tolower(gastro.raw@Rdye) == "red"); w_expected <- as.matrix(log2(rg$R)) - as.matrix(log2(rg$G)); w_expected[, idx] <- (-1)*w_expected[, idx]; stopifnot(is.matrix(w_raw), identical(dim(w_raw), dim(rg$R)), isTRUE(all.equal(w_raw, w_expected, check.attributes=FALSE)), sum(is.finite(w_raw)) > 0); cat("MAIGES_CORE_OK")'

    if output="$(Rscript --vanilla -e "${r_code}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: core microarray function test exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "MAIGES_CORE_OK" ]]; then
        printf 'FAIL: core microarray function test returned unexpected output: <%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: maigesPack loaded gastro dataset and calcA/calcW produced expected matrices\n'
}

main() {
    local failures=0

    if ! test_package_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_microarray_functions; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
