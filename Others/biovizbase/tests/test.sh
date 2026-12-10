#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
RSCRIPT="Rscript"
PKG="biovizBase"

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

test_bio_color_schemes() {
    local out rc

    # Exercise the exported getBioColor() data path with its documented
    # fixed ("default") palette and assert the exact named vectors the
    # package generates. Values come from R/color.R at 1.62.0.
    if ! out="$("${RSCRIPT}" -e '
        suppressPackageStartupMessages(library(biovizBase))
        dna <- getBioColor("DNA_BASES", source = "default")
        stopifnot(identical(names(dna), c("A", "T", "G", "C")))
        stopifnot(identical(unname(dna), c("#ABD9E9", "#2C7BB6", "#D7191C", "#FDAE61")))
        strand <- getBioColor("STRAND", source = "default")
        stopifnot(identical(names(strand), c("+", "-", "*")))
        stopifnot(identical(unname(strand), c("#1B9E77", "#7570B3", "#D95F02")))
        cat("bio-color-ok")
    ' 2>&1)"; then
        rc=$?
        printf 'FAIL: getBioColor check exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi

    if [[ "${out}" != "bio-color-ok" ]]; then
        printf 'FAIL: getBioColor result mismatch: expected=<bio-color-ok> actual=<%s>\n' \
            "${out}" >&2
        return 1
    fi

    printf 'PASS: getBioColor DNA_BASES and STRAND palettes\n'
}

main() {
    local failures=0

    if ! test_runtime_present; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_bio_color_schemes; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
