#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_pkgconfig_version() {
    local output rc
    if output="$(pkg-config --modversion simdjson 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --modversion simdjson exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: pkg-config version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi
    printf 'PASS: exact pkg-config version: %s\n' "${output}"
}

test_sjmin_cli() {
    local output rc expected_version
    if output="$(printf '{"a": 1, "b": [2, 3]}' | sjmin 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sjmin minify exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != '{"a":1,"b":[2,3]}' ]]; then
        printf 'FAIL: unexpected sjmin minify output: expected=<%s> actual=<%s>\n' \
            '{"a":1,"b":[2,3]}' "${output}" >&2
        return 1
    fi
    expected_version="sjmin (simdjson) ${EXPECTED_VERSION}"
    if output="$(sjmin --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sjmin --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "${expected_version}" ]]; then
        printf 'FAIL: sjmin version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_version}" "${output}" >&2
        return 1
    fi
    printf 'PASS: sjmin minifies JSON and reports exact version: %s\n' "${output}"
}

test_header_version() {
    local src="${WORKDIR}/version.cpp"
    local bin="${WORKDIR}/version_probe"
    local output rc
    cat > "${src}" <<'EOF'
#include <iostream>
#include "simdjson.h"
int main() {
    std::cout << SIMDJSON_VERSION << std::endl;
    return 0;
}
EOF
    if output="$(g++ -std=c++17 "${src}" -lsimdjson -o "${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: g++ compile of version probe exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if output="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version probe exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: header version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi
    printf 'PASS: header reports exact version: %s\n' "${output}"
}

test_quickstart_parse() {
    local src="${WORKDIR}/quickstart.cpp"
    local bin="${WORKDIR}/quickstart"
    local output rc
    printf '{"search_metadata":{"count":100}}\n' > "${WORKDIR}/twitter.json"
    cat > "${src}" <<'EOF'
#include <iostream>
#include "simdjson.h"
using namespace simdjson;
int main(void) {
    ondemand::parser parser;
    padded_string json = padded_string::load("twitter.json");
    ondemand::document tweets = parser.iterate(json);
    std::cout << uint64_t(tweets["search_metadata"]["count"]) << " results." << std::endl;
}
EOF
    if output="$(g++ -std=c++17 "${src}" -lsimdjson -o "${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: g++ compile of quickstart exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if output="$(cd "${WORKDIR}" && "${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: quickstart exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "100 results." ]]; then
        printf 'FAIL: unexpected quickstart output: expected=<%s> actual=<%s>\n' \
            "100 results." "${output}" >&2
        return 1
    fi
    printf 'PASS: on-demand JSON parsing returns parsed value\n'
}

main() {
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/simdjson-test.XXXXXX")"
    local failures=0
    test_pkgconfig_version || failures=$((failures + 1))
    test_sjmin_cli || failures=$((failures + 1))
    test_header_version || failures=$((failures + 1))
    test_quickstart_parse || failures=$((failures + 1))
    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi
    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
