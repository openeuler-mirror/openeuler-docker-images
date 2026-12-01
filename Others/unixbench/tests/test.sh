#!/bin/bash
: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# KunpengTest functional test for unixbench.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# unixbench is a benchmark suite with no --version flag. Its entry point is the
# "Run" perl script (the image's default CMD is "./Run dhry2reg"). Running it
# writes "BYTE UNIX Benchmarks (Version <ver>)" into its report file, which is
# used here as the authoritative runtime version evidence, and records the
# Dhrystone 2 (register variables) score in loops-per-second as the core
# functional result. "-i 1 -c 1" limits the run to a single iteration and a
# single parallel copy; the dhry2reg benchmark self-terminates after its fixed
# duration via SIGALRM.

UNIXBENCH_HOME="/opt/unixbench"
WORKDIR=""
REPORT=""
RUN_ATTEMPTED=0
RUN_OK=0
RUN_DIAG=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Run the unixbench entry script once, capturing stdout/stderr into a log file
# and pointing the report into a writable temporary directory. The result is
# cached so both test cases observe a single benchmark run.
run_benchmark() {
    if [ "${RUN_ATTEMPTED}" -eq 1 ]; then
        [ "${RUN_OK}" -eq 1 ]
        return
    fi
    RUN_ATTEMPTED=1

    if [ ! -x "${UNIXBENCH_HOME}/Run" ]; then
        RUN_DIAG="${UNIXBENCH_HOME}/Run not found or not executable"
        RUN_OK=0
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/unixbench-test.XXXXXX")"
    mkdir -p "${WORKDIR}/tmp" "${WORKDIR}/results"

    cd "${UNIXBENCH_HOME}" || {
        RUN_DIAG="cannot enter ${UNIXBENCH_HOME}"
        RUN_OK=0
        return 1
    }

    UB_TMPDIR="${WORKDIR}/tmp" \
    UB_RESULTDIR="${WORKDIR}/results" \
    UB_OUTPUT_FILE_NAME="unixbench-report" \
        ./Run -i 1 -c 1 dhry2reg >"${WORKDIR}/run.log" 2>&1

    REPORT="${WORKDIR}/results/unixbench-report"
    if [ -s "${REPORT}" ]; then
        RUN_OK=1
        return 0
    fi
    RUN_DIAG="Run produced no report (see ${WORKDIR}/run.log)"
    RUN_OK=0
    return 1
}

test_version() {
    local line ver
    if ! run_benchmark; then
        printf 'FAIL: %s\n' "${RUN_DIAG:-unknown run failure}"
        return 1
    fi
    line="$(grep -m1 'BYTE UNIX Benchmarks (Version' "${REPORT}" || true)"
    ver="$(printf '%s\n' "${line}" | sed -nE 's/.*\(Version ([^)]+)\).*/\1/p' | head -n1)"
    if [ -n "${ver}" ] && [ "${ver}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact UnixBench version %s\n' "${ver}"
        return 0
    fi
    printf 'FAIL: expected UnixBench version %s, got: %s\n' \
        "${EXPECTED_VERSION}" "${ver:-<none>}"
    return 1
}

test_core_function() {
    local line score
    if ! run_benchmark; then
        printf 'FAIL: %s\n' "${RUN_DIAG:-unknown run failure}"
        return 1
    fi
    line="$(grep -m1 'Dhrystone 2 using register variables' "${REPORT}" || true)"
    score="$(printf '%s\n' "${line}" | grep -oE '[0-9]+(\.[0-9]+)? +lps' | awk 'NR==1 { print $1 }')"
    if [ -n "${score}" ] && awk -v s="${score}" 'BEGIN { exit !(s ~ /^[0-9]+([.][0-9]+)?$/ && s + 0 > 0) }'; then
        printf 'PASS: dhry2reg benchmark score %s lps\n' "${score}"
        return 0
    fi
    printf 'FAIL: dhry2reg score missing or invalid in report\n'
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"