#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Functional test for AMG (LLNL parallel algebraic multigrid solver).
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# Version evidence: the AMG driver (test/amg) exposes no --version/version
# output and embeds no immutable build identifier; the image version is the
# upstream git branch/tag (1.2). Version is therefore verified by the
# pipeline against upstream tag/commit/artifact evidence, not by any command
# inside the image, so no self-proving version assertion is added here.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

AMG_BIN="amg"
MPIRUN_BIN="mpirun"

WORKDIR=""
SOLVER_PID=""

cleanup() {
    if [ -n "${SOLVER_PID}" ]; then
        kill "${SOLVER_PID}" 2>/dev/null
        wait "${SOLVER_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

have_bins() {
    command -v "${MPIRUN_BIN}" >/dev/null 2>&1 && command -v "${AMG_BIN}" >/dev/null 2>&1
}

test_help() {
    local out
    if ! have_bins; then
        printf 'FAIL: %s or %s not found in PATH\n' "${AMG_BIN}" "${MPIRUN_BIN}"
        return 1
    fi
    out="$("${MPIRUN_BIN}" --allow-run-as-root -np 1 "${AMG_BIN}" -help 2>&1 || true)"
    if printf '%s' "${out}" | grep -q "Usage:" \
            && printf '%s' "${out}" | grep -q -- "-problem <ID>"; then
        printf 'PASS: amg -help prints driver usage\n'
        return 0
    fi
    printf 'FAIL: unexpected amg -help output: %s\n' \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

test_solve() {
    local outfile rc i out
    if ! have_bins; then
        printf 'FAIL: %s or %s not found in PATH\n' "${AMG_BIN}" "${MPIRUN_BIN}"
        return 1
    fi
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/amg-test.XXXXXX")"
    outfile="${WORKDIR}/solve.out"
    "${MPIRUN_BIN}" --allow-run-as-root -np 1 "${AMG_BIN}" \
        -problem 1 -n 4 4 4 -P 1 1 1 >"${outfile}" 2>&1 &
    SOLVER_PID=$!
    i=0
    while kill -0 "${SOLVER_PID}" 2>/dev/null && [ "${i}" -lt 120 ]; do
        sleep 1
        i=$((i + 1))
    done
    if kill -0 "${SOLVER_PID}" 2>/dev/null; then
        printf 'FAIL: amg solve did not finish within 120s\n'
        return 1
    fi
    wait "${SOLVER_PID}" 2>/dev/null
    rc=$?
    SOLVER_PID=""
    out="$(cat "${outfile}")"
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: amg solve exited %s: %s\n' "${rc}" \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    if printf '%s' "${out}" | grep -q "Iterations = " \
            && printf '%s' "${out}" | grep -q "Final Relative Residual Norm = " \
            && printf '%s' "${out}" | grep -q "Figure of Merit (FOM_1)"; then
        printf 'PASS: AMG solved the 3D Laplacian and reported iterations/residual/FOM\n'
        return 0
    fi
    printf 'FAIL: unexpected solve output: %s\n' \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

main() {
    local failures=0
    test_help || failures=$((failures + 1))
    test_solve || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"