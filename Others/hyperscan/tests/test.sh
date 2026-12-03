#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Functional test for Hyperscan (high-performance multiple-regex library).
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# Version evidence: Hyperscan's runtime API reports the internal release string
# (a three-component version plus a build date) generated from the upstream
# CMakeLists.txt. For this image's upstream tag the internal release string
# differs from the four-component image version, and the CLI tools that could
# print it are intentionally excluded from the build. Therefore no in-image
# version assertion is made; the pipeline verifies EXPECTED_VERSION against the
# upstream tag/commit/artifact evidence. This script instead exercises the real
# compile-and-scan data path of the installed library.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Run a command with a bounded wall-clock budget without relying on `timeout`
# being present in the image. Returns 124 when the process had to be killed.
run_bounded() {
    local limit="$1"
    local outfile="$2"
    local pid i rc
    shift 2
    "$@" >"${outfile}" 2>&1 &
    pid=$!
    i=0
    while kill -0 "${pid}" 2>/dev/null && [ "${i}" -lt "${limit}" ]; do
        sleep 1
        i=$((i + 1))
    done
    if kill -0 "${pid}" 2>/dev/null; then
        kill -9 "${pid}" 2>/dev/null
        wait "${pid}" 2>/dev/null
        return 124
    fi
    wait "${pid}" 2>/dev/null
    rc=$?
    return "${rc}"
}

find_include_dir() {
    local d
    for d in /usr/local/include/hs /usr/local/include /usr/include/hs /usr/include; do
        if [ -f "${d}/hs.h" ]; then
            printf '%s\n' "${d}"
            return 0
        fi
    done
    return 1
}

find_lib_dir() {
    local d
    for d in /usr/local/lib /usr/local/lib64 /usr/lib /usr/lib64 /lib /lib64; do
        if [ -e "${d}/libhs.so" ] || [ -e "${d}/libhs.so.5" ]; then
            printf '%s\n' "${d}"
            return 0
        fi
    done
    return 1
}

test_regex_engine() {
    local inc lib rc out want
    inc="$(find_include_dir || true)"
    lib="$(find_lib_dir || true)"
    if [ -z "${inc}" ] || [ -z "${lib}" ]; then
        printf 'FAIL: installed Hyperscan headers/library not found (include=%s lib=%s)\n' \
            "${inc:-none}" "${lib:-none}"
        return 1
    fi
    if ! command -v g++ >/dev/null 2>&1; then
        printf 'FAIL: g++ is not available to build the Hyperscan API test\n'
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/hyperscan-test.XXXXXX")"

    cat >"${WORKDIR}/hs_test.cpp" <<'CPP'
#include <hs.h>
#include <stdio.h>
#include <string.h>

static int on_match(unsigned int id, unsigned long long from,
                    unsigned long long to, unsigned int flags, void *ctx) {
    int *count = (int *)ctx;
    (void)flags;
    *count += 1;
    printf("match %u %llu %llu\n", id, from, to);
    return 0;
}

int main(void) {
    const char *input = "abc foo123bar xyz foo7bar";
    const char *pattern = "foo[0-9]+bar";
    hs_database_t *db = NULL;
    hs_compile_error_t *cerr = NULL;
    hs_scratch_t *scratch = NULL;
    int count = 0;

    if (hs_compile(pattern, HS_FLAG_SOM_LEFTMOST, HS_MODE_BLOCK, NULL,
                   &db, &cerr) != HS_SUCCESS) {
        fprintf(stderr, "compile failed: %s\n",
                cerr ? cerr->message : "unknown error");
        if (cerr) {
            hs_free_compile_error(cerr);
        }
        return 2;
    }
    if (hs_alloc_scratch(db, &scratch) != HS_SUCCESS) {
        fprintf(stderr, "scratch allocation failed\n");
        hs_free_database(db);
        return 3;
    }
    if (hs_scan(db, input, (unsigned int)strlen(input), 0, scratch,
                on_match, &count) != HS_SUCCESS) {
        fprintf(stderr, "scan failed\n");
        hs_free_scratch(scratch);
        hs_free_database(db);
        return 4;
    }
    hs_free_scratch(scratch);
    hs_free_database(db);
    printf("total %d\n", count);
    if (count != 2) {
        fprintf(stderr, "expected 2 matches, got %d\n", count);
        return 5;
    }
    return 0;
}
CPP

    run_bounded 180 "${WORKDIR}/build.log" \
        g++ "${WORKDIR}/hs_test.cpp" -o "${WORKDIR}/hs_test" \
        -I"${inc}" -L"${lib}" -lhs
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: failed to build Hyperscan API test (rc=%s): %s\n' "${rc}" \
            "$(tr '\n' ' ' <"${WORKDIR}/build.log" | cut -c1-300)"
        return 1
    fi

    run_bounded 30 "${WORKDIR}/run.log" \
        env LD_LIBRARY_PATH="${lib}:/usr/local/lib:/usr/local/lib64:${LD_LIBRARY_PATH}" \
        "${WORKDIR}/hs_test"
    rc=$?
    out="$(cat "${WORKDIR}/run.log")"
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: Hyperscan scan test exited %s: %s\n' "${rc}" \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
    for want in "match 0 4 13" "match 0 18 25" "total 2"; do
        if ! printf '%s\n' "${out}" | grep -qxF "${want}"; then
            printf 'FAIL: missing expected Hyperscan output line "%s"; got: %s\n' \
                "${want}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
            return 1
        fi
    done
    printf 'PASS: Hyperscan compiled a regex and reported the expected match offsets\n'
    return 0
}

main() {
    local failures=0
    test_regex_engine || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
