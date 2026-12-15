#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PCRE2_CONFIG="/usr/local/bin/pcre2-config"
PCRE2_GREP="/usr/local/bin/pcre2grep"
WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

assert_tool() {
    local tool="$1"

    if [[ ! -x "${tool}" ]]; then
        fail "required executable not found: ${tool}"
        return 1
    fi
}

test_version() {
    local output rc

    if ! assert_tool "${PCRE2_CONFIG}"; then
        return 1
    fi

    if output="$("${PCRE2_CONFIG}" --version 2>&1)"; then
        :
    else
        rc=$?
        fail "pcre2-config --version exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_library_match() {
    local src="${WORKDIR}/pcre2_probe.c"
    local bin="${WORKDIR}/pcre2_probe"
    local flags output rc matched

    if ! assert_tool "${PCRE2_CONFIG}"; then
        return 1
    fi

    cat > "${src}" <<'EOF'
#define PCRE2_CODE_UNIT_WIDTH 8
#include <pcre2.h>
#include <stdio.h>
#include <string.h>

int main(void)
{
    const char *pattern = "(\\d+)-(\\w+)";
    const char *subject = "order 42-abc done";
    pcre2_code *re;
    pcre2_match_data *match_data;
    PCRE2_SIZE *ovector;
    PCRE2_SIZE erroroffset;
    int errornumber;
    int rc;

    re = pcre2_compile((PCRE2_SPTR)pattern, PCRE2_ZERO_TERMINATED, 0,
                       &errornumber, &erroroffset, NULL);
    if (re == NULL) {
        fprintf(stderr, "pcre2_compile failed at offset %lu\n",
                (unsigned long)erroroffset);
        return 1;
    }

    match_data = pcre2_match_data_create_from_pattern(re, NULL);
    if (match_data == NULL) {
        fprintf(stderr, "pcre2_match_data_create_from_pattern failed\n");
        pcre2_code_free(re);
        return 1;
    }

    rc = pcre2_match(re, (PCRE2_SPTR)subject, strlen(subject), 0, 0,
                     match_data, NULL);
    if (rc < 0) {
        fprintf(stderr, "pcre2_match failed: %d\n", rc);
        pcre2_match_data_free(match_data);
        pcre2_code_free(re);
        return 1;
    }

    ovector = pcre2_get_ovector_pointer(match_data);
    printf("MATCH=%.*s\n", (int)(ovector[1] - ovector[0]),
           subject + ovector[0]);

    pcre2_match_data_free(match_data);
    pcre2_code_free(re);
    return 0;
}
EOF

    if flags="$("${PCRE2_CONFIG}" --cflags --libs8 2>&1)"; then
        :
    else
        rc=$?
        fail "pcre2-config --cflags --libs8 exited ${rc}: ${flags}"
        return 1
    fi

    if output="$(gcc -o "${bin}" "${src}" ${flags} 2>&1)"; then
        :
    else
        rc=$?
        fail "compiling/linking against libpcre2-8 failed (exit ${rc}): ${output}"
        return 1
    fi

    if output="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        fail "PCRE2 match probe exited ${rc}: ${output}"
        return 1
    fi

    matched="$(printf '%s\n' "${output}" | sed -n 's/^MATCH=//p')"
    if [[ "${matched}" != "42-abc" ]]; then
        fail "match result mismatch: expected=<42-abc> actual=<${matched}>"
        return 1
    fi

    printf 'PASS: libpcre2-8 compiled and matched: %s\n' "${matched}"
}

test_grep_only_matching() {
    local output rc expected

    if ! assert_tool "${PCRE2_GREP}"; then
        return 1
    fi

    if output="$(printf 'abc 123 def 456\n' | "${PCRE2_GREP}" -o '[0-9]+' 2>&1)"; then
        :
    else
        rc=$?
        fail "pcre2grep exited ${rc}: ${output}"
        return 1
    fi

    expected=$'123\n456'
    if [[ "${output}" != "${expected}" ]]; then
        fail "pcre2grep -o output mismatch: expected=<${expected}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: pcre2grep extracted matches: %s\n' "$(printf '%s' "${output}" | tr '\n' ' ')"
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d)"
    if [[ ! -d "${WORKDIR}" ]]; then
        printf 'FAIL: cannot create temporary working directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_library_match; then
        failures=$((failures + 1))
    fi
    if ! test_grep_only_matching; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
