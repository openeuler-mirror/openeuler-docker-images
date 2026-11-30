#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# CubeP3M is an MPI+OpenMP N-body code compiled from source. The image keeps
# the upstream git checkout at /opt/cubep3m and builds the executable in its
# source_threads directory. The binary has no --version flag and no embedded
# version string; the only version metadata available at runtime is the git
# checkout (commit SHA and branch), so the version assertion reads that.
CUBEP3M_HOME="/opt/cubep3m"
CUBEP3M_BIN="${CUBEP3M_HOME}/source_threads/cubep3m"

# The image installs OpenMPI whose launchers live under /usr/lib64/openmpi/bin.
export PATH="/usr/lib64/openmpi/bin:${PATH}"

# OpenMPI refuses to run as root unless explicitly allowed; keep the test
# independent of how the container is launched.
export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/cubep3m-test.XXXXXX")"
trap 'rm -rf "${WORKDIR}"' EXIT

test_version() {
    local full short branch

    if ! command -v git >/dev/null 2>&1; then
        printf 'FAIL: git not available to read source version metadata\n' >&2
        return 1
    fi
    if [ ! -d "${CUBEP3M_HOME}/.git" ]; then
        printf 'FAIL: source checkout metadata missing at %s/.git\n' "${CUBEP3M_HOME}" >&2
        return 1
    fi

    full="$(git -C "${CUBEP3M_HOME}" rev-parse HEAD 2>/dev/null)"
    short="$(git -C "${CUBEP3M_HOME}" rev-parse --short HEAD 2>/dev/null)"
    branch="$(git -C "${CUBEP3M_HOME}" rev-parse --abbrev-ref HEAD 2>/dev/null)"

    if [ -z "${full}" ]; then
        printf 'FAIL: unable to read git version metadata from %s\n' "${CUBEP3M_HOME}" >&2
        return 1
    fi

    if [ "${full}" = "${EXPECTED_VERSION}" ] || \
       [ "${short}" = "${EXPECTED_VERSION}" ] || \
       [ "${branch}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact source version %s (git %s on %s)\n' \
            "${EXPECTED_VERSION}" "${short}" "${branch}"
        return 0
    fi

    printf 'FAIL: version mismatch: expected=<%s> got git HEAD=<%s> branch=<%s>\n' \
        "${EXPECTED_VERSION}" "${short}" "${branch}" >&2
    return 1
}

test_binary_linkage() {
    local bin="${CUBEP3M_BIN}"
    local ldd_out lib

    if [ ! -e "${bin}" ]; then
        printf 'FAIL: cubep3m binary not found at %s\n' "${bin}" >&2
        return 1
    fi
    if [ ! -x "${bin}" ]; then
        printf 'FAIL: cubep3m binary is not executable: %s\n' "${bin}" >&2
        return 1
    fi

    ldd_out="$(ldd "${bin}" 2>&1 || true)"

    if printf '%s\n' "${ldd_out}" | grep -q 'not found'; then
        printf 'FAIL: cubep3m has unresolved shared-library dependencies\n' >&2
        printf '%s\n' "${ldd_out}" >&2
        return 1
    fi

    for lib in libsrfftw_mpi libsfftw_mpi libmpi; do
        if ! printf '%s\n' "${ldd_out}" | grep -q "${lib}"; then
            printf 'FAIL: cubep3m is not linked against %s\n' "${lib}" >&2
            printf '%s\n' "${ldd_out}" >&2
            return 1
        fi
    done

    printf 'PASS: cubep3m is a valid binary linked against MPI and single-precision MPI FFTW2\n'
    return 0
}

test_mpi_run() {
    local bin="${CUBEP3M_BIN}"
    local mpirun out donefile pid i

    mpirun="$(command -v mpirun 2>/dev/null || true)"
    if [ -z "${mpirun}" ]; then
        printf 'FAIL: mpirun launcher not found on PATH\n' >&2
        return 1
    fi

    out="${WORKDIR}/cubep3m.out"
    donefile="${WORKDIR}/cubep3m.done"

    # Launch under a single MPI rank (the compiled parameters use nodes_dim=1)
    # and wait, bounded, for MPI initialization to print the DIAG configuration
    # or for the process to exit (it aborts on the stale, unset data paths in
    # variable_initialize after MPI/FFTW startup has already run).
    ( GFORTRAN_UNBUFFERED_ALL=1 GFORTRAN_UNBUFFERED_PRECONNECTED=1 \
        "${mpirun}" -np 1 "${bin}" >"${out}" 2>&1; echo "$?" >"${donefile}" ) &
    pid=$!

    i=0
    while [ "${i}" -lt 30 ]; do
        if grep -q 'cubepm running on' "${out}" 2>/dev/null; then
            break
        fi
        if [ -s "${donefile}" ]; then
            break
        fi
        sleep 1
        i=$((i + 1))
    done

    if ! [ -s "${donefile}" ]; then
        kill "${pid}" 2>/dev/null || true
    fi
    wait "${pid}" 2>/dev/null || true

    if ! grep -q 'cubepm running on' "${out}" 2>/dev/null; then
        printf 'FAIL: cubep3m did not report MPI startup configuration\n' >&2
        tail -n 40 "${out}" >&2
        return 1
    fi

    if ! grep -q 'cells in mesh' "${out}" 2>/dev/null; then
        printf 'FAIL: cubep3m did not report its compiled mesh size\n' >&2
        tail -n 40 "${out}" >&2
        return 1
    fi

    printf 'PASS: cubep3m launched under MPI and reported its compiled mesh configuration\n'
    return 0
}

main() {
    local failures=0

    test_version        || failures=$((failures + 1))
    test_binary_linkage || failures=$((failures + 1))
    test_mpi_run        || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi

    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"
