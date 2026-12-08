#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="gnuplot"
PNG_OUT="/tmp/gnuplot-core-test.png"
DATA_FILE="/tmp/gnuplot-data-test.dat"

# Strip leading/trailing whitespace. gnuplot's print can prefix a value
# with a separator or trailing newline, so compare the trimmed value.
trim() {
    local s="$1"
    s="${s#"${s%%[![:space:]]*}"}"
    s="${s%"${s##*[![:space:]]}"}"
    printf '%s' "${s}"
}

test_version() {
    local output rc major patch actual

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --version exited %s: %s\n' \
            "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    # gnuplot prints "gnuplot <major.minor> patchlevel <patch>" and stores
    # gnuplot_version="6.0" plus gnuplot_patchlevel="6" for release 6.0.6.
    if [[ "${output}" =~ ^gnuplot[[:space:]]+([0-9]+(\.[0-9]+)+)[[:space:]]+patchlevel[[:space:]]+([0-9]+) ]]; then
        major="${BASH_REMATCH[1]}"
        patch="${BASH_REMATCH[3]}"
        actual="${major}.${patch}"
    else
        printf 'FAIL: cannot parse version from output: <%s>\n' "${output}" >&2
        return 1
    fi

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
}

test_expression() {
    local output rc

    if output="$("${BINARY}" -e 'print 6*7' 2>&1 < /dev/null)"; then
        :
    else
        rc=$?
        printf 'FAIL: expression evaluation exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    # gnuplot's print may emit a leading tab/space; the evaluated value is 42.
    output="$(trim "${output}")"
    if [[ "${output}" != "42" ]]; then
        printf 'FAIL: expression result mismatch: expected=<42> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: expression evaluation: %s\n' "${output}"
}

test_data_file() {
    local output rc expected="5 30"

    printf '0 0\n1 1\n2 4\n3 9\n4 16\n' > "${DATA_FILE}"

    # stats reads the file's second column (y = 0,1,4,9,16), exposing
    # STATS_records (5 in-range records) and STATS_sum (30). The trailing
    # int() yields an exact integer string to compare.
    if output="$("${BINARY}" -e "stats '${DATA_FILE}' using 2 nooutput; print STATS_records, int(STATS_sum)" 2>&1 < /dev/null)"; then
        :
    else
        rc=$?
        printf 'FAIL: data-file stats command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    output="$(trim "${output}")"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: data-file stats mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: file-driven stats: %s\n' "${output}"
}

test_plot_png() {
    local output rc signature b0 b1 b2 b3 b4 b5 b6 b7 width height

    if ! command -v od >/dev/null 2>&1; then
        printf 'FAIL: od is required to inspect the PNG header\n' >&2
        return 1
    fi

    rm -f "${PNG_OUT}"

    if output="$("${BINARY}" -e "set terminal png size 320,240; set output '${PNG_OUT}'; plot sin(x) title 'sin'" 2>&1 < /dev/null)"; then
        :
    else
        rc=$?
        printf 'FAIL: png plot command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${PNG_OUT}" ]]; then
        printf 'FAIL: gnuplot produced no non-empty png file: %s\n' "${PNG_OUT}" >&2
        printf 'gnuplot output: %s\n' "${output}" >&2
        return 1
    fi

    signature="$(od -An -tx1 -N8 "${PNG_OUT}" 2>/dev/null | tr -d ' \n')"
    if [[ "${signature}" != "89504e470d0a1a0a" ]]; then
        printf 'FAIL: output is not a PNG, signature=<%s>\n' "${signature}" >&2
        return 1
    fi

    # IHDR width and height are the 4 bytes at offsets 16 and 20 (big-endian).
    read -r b0 b1 b2 b3 b4 b5 b6 b7 < <(od -An -tu1 -j16 -N8 "${PNG_OUT}")
    width=$(( (b0 << 24) | (b1 << 16) | (b2 << 8) | b3 ))
    height=$(( (b4 << 24) | (b5 << 16) | (b6 << 8) | b7 ))
    if [[ "${width}" != "320" || "${height}" != "240" ]]; then
        printf 'FAIL: PNG dimensions mismatch: expected=<320x240> actual=<%sx%s>\n' \
            "${width}" "${height}" >&2
        return 1
    fi

    printf 'PASS: rendered sin(x) to %sx%s PNG\n' "${width}" "${height}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_expression; then
        failures=$((failures + 1))
    fi
    if ! test_data_file; then
        failures=$((failures + 1))
    fi
    if ! test_plot_png; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
