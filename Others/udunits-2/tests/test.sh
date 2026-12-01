#!/bin/bash
# KunpengTest: version-evidence=upstream
# Functional test for udunits-2 (UDUNITS-2).
#
# The udunits2 command-line utility ships no "--version" flag and the image is
# built from source (no rpm/dpkg metadata), so there is no runtime-accessible
# semantic version to compare against EXPECTED_VERSION. Version provenance is
# therefore verified by the pipeline against the upstream tag v<version>
# (github.com/Unidata/UDUNITS-2). This script only performs real functional
# assertions on the compiled "udunits2" utility.
#
# Note: the "-H <have>" / "-W <want>" options run a one-shot, non-interactive
# conversion (no stdin needed) as documented in the upstream usage() of
# prog/udunits2.c and in doc/image-info.yml.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

UDUNITS2_BIN="udunits2"

find_bin() {
    local name="$1" p
    if command -v "${name}" >/dev/null 2>&1; then
        command -v "${name}"
        return 0
    fi
    for p in /usr/local/bin/"${name}" /usr/bin/"${name}" /bin/"${name}"; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

udunits2_convert() {
    local have="$1" want="$2"
    LC_ALL=C "${UDUNITS2_BIN}" -H "${have}" -W "${want}" 2>&1 || true
}

test_conversion_linear() {
    local out
    out="$(udunits2_convert km m)"
    if [ -z "${out}" ]; then
        printf 'FAIL: udunits2 produced no output for km -> m\n'
        return 1
    fi
    if printf '%s\n' "${out}" | grep -q "1 km = 1000 m"; then
        printf 'PASS: udunits2 converts 1 km -> 1000 m\n'
        return 0
    fi
    printf 'FAIL: expected "1 km = 1000 m", got: %s\n' \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

test_conversion_offset() {
    local out
    out="$(udunits2_convert degC degF)"
    if [ -z "${out}" ]; then
        printf 'FAIL: udunits2 produced no output for degC -> degF\n'
        return 1
    fi
    if printf '%s\n' "${out}" | grep -q "1 degC = 33.8 degF"; then
        printf 'PASS: udunits2 converts 1 degC -> 33.8 degF\n'
        return 0
    fi
    printf 'FAIL: expected "1 degC = 33.8 degF", got: %s\n' \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

main() {
    local failures=0

    if ! UDUNITS2_BIN="$(find_bin udunits2 2>/dev/null)"; then
        printf 'FATAL: udunits2 binary not found in PATH or /usr/local/bin\n'
        return 1
    fi

    test_conversion_linear || failures=$((failures + 1))
    test_conversion_offset || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"