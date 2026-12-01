#!/bin/bash
# KunpengTest: version-evidence=upstream
# openvelinux packages the openvelinux/flamegraph Perl scripts (flamegraph.pl,
# stackcollapse-perf.pl, ...). These scripts expose no --version and no immutable
# build identifier; the image version "1.0" corresponds to the upstream git tag
# "velinux/1.0+velinux2" consumed by the Dockerfile download URL. Version
# reconciliation therefore happens in the pipeline against upstream tag/commit/
# artifact evidence, not inside this image. The assertions below verify the real
# flamegraph functionality end-to-end.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

FLAMEGRAPH="/usr/local/bin/flamegraph.pl"
STACKCOLLAPSE="/usr/local/bin/stackcollapse-perf.pl"

test_binaries() {
    if [ ! -x "${FLAMEGRAPH}" ]; then
        printf 'FAIL: %s is not executable\n' "${FLAMEGRAPH}"
        return 1
    fi
    if [ ! -x "${STACKCOLLAPSE}" ]; then
        printf 'FAIL: %s is not executable\n' "${STACKCOLLAPSE}"
        return 1
    fi
    printf 'PASS: flamegraph.pl and stackcollapse-perf.pl are present and executable\n'
}

test_flamegraph_svg() {
    local out
    out="$(printf 'kptest_root;kptest_mid;kptest_leaf 100\n' | "${FLAMEGRAPH}" 2>/dev/null || true)"
    if printf '%s' "${out}" | grep -q '<svg' \
       && printf '%s' "${out}" | grep -q '</svg>' \
       && printf '%s' "${out}" | grep -q 'kptest_leaf' \
       && printf '%s' "${out}" | grep -q '100 samples'; then
        printf 'PASS: flamegraph.pl rendered a valid SVG with the folded stack frame and count\n'
        return 0
    fi
    printf 'FAIL: flamegraph.pl output lacks <svg>/</svg>, the frame or the count (got %s bytes)\n' "${#out}"
    return 1
}

main() {
    local failures=0

    test_binaries       || failures=$((failures + 1))
    test_flamegraph_svg || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"