#!/bin/bash
# KunpengTest: version-evidence=upstream

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# SeisSol has no --version flag. The only version string it emits is the
# build-time "Version:" banner, which is the output of `git describe --always`
# over a shallow clone of the upstream branch (i.e. a commit id, possibly with
# a "(modified)" suffix), not the semantic tag "202103.Sumatra". It therefore
# cannot be compared against EXPECTED_VERSION. The pipeline verifies the exact
# build against upstream git tag/commit/artifact evidence; the tests below only
# assert real functional behaviour of the shipped binary.

# The Dockerfile installs SeisSol as /usr/local/bin/SeisSol (a symlink to the
# Release elastic binary) and puts the OpenMPI launchers on PATH via
# /usr/lib64/openmpi/bin. Keep the test independent of how the container was
# launched by exporting these explicitly.
export PATH="/usr/local/bin:/usr/lib64/openmpi/bin:${PATH}"

SEISSOL_BIN="/usr/local/bin/SeisSol"
MPIRUN_BIN="mpirun"

# OpenMPI refuses to run as root unless explicitly allowed; the image CMD uses
# `mpirun --allow-run-as-root`. Set the environment fallbacks as well.
export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

test_binary() {
    if [ ! -x "${SEISSOL_BIN}" ]; then
        printf 'FAIL: %s is not an executable file\n' "${SEISSOL_BIN}" >&2
        return 1
    fi
    if ! command -v "${MPIRUN_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: %s not found on PATH\n' "${MPIRUN_BIN}" >&2
        return 1
    fi
    printf 'PASS: SeisSol binary and mpirun launcher are available\n'
}

test_help() {
    local out
    out="$("${MPIRUN_BIN}" --allow-run-as-root -np 1 "${SEISSOL_BIN}" --help 2>&1 || true)"

    if ! printf '%s\n' "${out}" | grep -q 'Usage:'; then
        printf 'FAIL: --help did not print the usage message\n' >&2
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -q 'parameter file'; then
        printf 'FAIL: --help did not describe the parameter file argument\n' >&2
        return 1
    fi

    printf 'PASS: --help prints the usage message and parameter file argument\n'
}

test_version_banner() {
    local out
    out="$("${MPIRUN_BIN}" --allow-run-as-root -np 1 "${SEISSOL_BIN}" --help 2>&1 || true)"

    if ! printf '%s\n' "${out}" | grep -q 'Welcome to SeisSol'; then
        printf 'FAIL: run output is missing the SeisSol welcome banner\n' >&2
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -q 'Version:'; then
        printf 'FAIL: run output is missing the compiled-in Version banner\n' >&2
        return 1
    fi

    printf 'PASS: SeisSol welcome banner and compiled-in version banner are printed\n'
}

main() {
    local failures=0

    if ! test_binary; then
        failures=$((failures + 1))
    fi
    if ! test_help; then
        failures=$((failures + 1))
    fi
    if ! test_version_banner; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"