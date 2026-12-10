#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

RSCRIPT="Rscript"
PKG="metapod"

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
suppressPackageStartupMessages(library(metapod))
set.seed(20000)
p1 <- runif(1000)
p2 <- runif(1000)
p3 <- runif(1000)

out <- combineParallelPValues(list(p1, p2, p3), method = "fisher")
reference <- pchisq(-2 * (log(p1) + log(p2) + log(p3)), df = 6, lower.tail = FALSE)
stopifnot(length(out$p.value) == 1000)
stopifnot(isTRUE(all.equal(out$p.value, reference, tolerance = 1e-12)))
stopifnot(length(out$representative) == 1000)
stopifnot(length(out$influential) == 3)
stopifnot(all(vapply(out$influential, length, integer(1)) == 1000))

edge <- combineParallelPValues(list(c(0, 1), c(0, 1)), method = "fisher")
stopifnot(identical(edge$p.value, c(0, 1)))

grouping <- sample(100, length(p1), replace = TRUE)
gout <- combineGroupedPValues(p1, grouping, method = "simes")
stopifnot(length(gout$p.value) == length(unique(grouping)))
stopifnot(all(gout$p.value >= 0 & gout$p.value <= 1))

effects <- list(rnorm(1000), rnorm(1000), rnorm(1000))
pvals <- list(p1, p2, p3)
dirs <- countParallelDirection(pvals, effects, p.threshold = 0.05)
stopifnot(identical(names(dirs), c("down", "up")))
stopifnot(length(dirs$up) == 1000, length(dirs$down) == 1000)
stopifnot(all(dirs$up >= 0 & dirs$up <= length(pvals)))
stopifnot(all(dirs$down >= 0 & dirs$down <= length(pvals)))

cat("CORE_OK: fisher/grouped/count for", length(p1), "tests\n")
EOF
)"; then
        :
    else
        rc=$?
        printf 'FAIL: core function exited %s:\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"CORE_OK:"* ]]; then
        printf 'FAIL: core function did not complete successfully:\n%s\n' \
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
