#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="ww3"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

has_line() {
    local haystack="$1"
    local needle="$2"

    [[ $'\n'"${haystack}"$'\n' == *$'\n'"${needle}"$'\n'* ]]
}

test_version() {
    local output rc version

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "ww3, version ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<ww3, version %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    if ! version="$(python3 -c 'import importlib.metadata; print(importlib.metadata.version("bmi-wavewatch3"))' 2>&1)"; then
        printf 'FAIL: package metadata lookup failed: %s\n' "${version}" >&2
        return 1
    fi
    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: package metadata version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_info_output() {
    local output rc

    if output="$("${BINARY}" info 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: info command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    local line
    for line in \
        "[wavewatch3.sources.multigrid]" \
        "grids = ['ak_10m', 'ak_4m', 'ao_30m', 'at_10m', 'at_4m', 'ep_10m', 'glo_30m', 'wc_10m', 'wc_4m']" \
        "quantities = ['dp', 'hs', 'tp', 'wind']" \
        "min_date = '2005-02-01'" \
        "max_date = '2019-05-31'" \
        "endpoint = 'https://polar.ncep.noaa.gov/waves/hindcasts/multi_1'"
    do
        if ! has_line "${output}" "${line}"; then
            printf 'FAIL: info output missing expected line: %s\n' "${line}" >&2
            printf 'info output was:\n%s\n' "${output}" >&2
            return 1
        fi
    done

    printf 'PASS: info reports multigrid source metadata and endpoint\n'
}

test_url_construction() {
    local output rc
    local expected="https://polar.ncep.noaa.gov/waves/hindcasts/multi_1/201005/gribs/multi_1.glo_30m.hs.201005.grb2"

    if output="$("${BINARY}" url --grid glo_30m --quantity hs 2010-05-22 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: url command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: url mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: url constructs expected WAVEWATCH III data URL\n'
}

test_fetch_dry_run() {
    local output rc
    local expected="https://polar.ncep.noaa.gov/waves/hindcasts/multi_1/201005/gribs/multi_1.glo_30m.hs.201005.grb2"

    if output="$("${BINARY}" -v fetch --dry-run --grid glo_30m --quantity hs 2010-05-22 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: fetch --dry-run exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: fetch --dry-run output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: fetch --dry-run resolves the data URL without downloading\n'
}

test_clean_cache() {
    local output rc cache_file

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/ww3-test.XXXXXX")" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }
    cache_file="${WORK_DIR}/multi_1.glo_30m.hs.201005.grb2"
    : > "${cache_file}"

    if output="$("${BINARY}" clean --cache-dir "${WORK_DIR}" --dry-run 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: clean --dry-run exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -f "${cache_file}" ]]; then
        printf 'FAIL: clean --dry-run removed cache file %s\n' "${cache_file}" >&2
        return 1
    fi
    if ! has_line "${output}" "rm ${cache_file}"; then
        printf 'FAIL: clean --dry-run did not report removal of %s\n' "${cache_file}" >&2
        printf 'clean --dry-run output was:\n%s\n' "${output}" >&2
        return 1
    fi

    if output="$("${BINARY}" clean --cache-dir "${WORK_DIR}" --yes 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: clean --yes exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ -e "${cache_file}" ]]; then
        printf 'FAIL: clean --yes did not remove cache file %s\n' "${cache_file}" >&2
        return 1
    fi

    printf 'PASS: clean removes cached WAVEWATCH III files\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_info_output; then
        failures=$((failures + 1))
    fi
    if ! test_url_construction; then
        failures=$((failures + 1))
    fi
    if ! test_fetch_dry_run; then
        failures=$((failures + 1))
    fi
    if ! test_clean_cache; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
