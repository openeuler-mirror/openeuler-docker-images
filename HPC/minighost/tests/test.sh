#!/bin/bash
# KunpengTest: version-evidence=upstream

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# miniGhost is an MPI halo-exchange mini-app (Mantevo suite). The image builds
# /opt/miniGhost/ref/miniGhost.x and installs OpenMPI whose launchers live in
# /usr/lib64/openmpi/bin (added to PATH in the Dockerfile). The documented
# invocation is `mpirun --allow-run-as-root -np 4 ./miniGhost.x`. The program
# reports its own version (MG_VERSION in ref/MG_CONSTANTS.F) only when the
# performance report is enabled (--report_perf > 0).
#
# miniGhost publishes no release tags; the build pins a fixed upstream commit,
# so EXPECTED_VERSION is a commit SHA (or a 1.0.0 directory alias), not a
# semantic version exposed by an independent in-image package database. There
# is no independent version source to compare with EXPECTED_VERSION here; the
# pipeline verifies the pinned commit/tag against upstream, and this script
# asserts real report/MPI data-path behaviour instead.

export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

MINIGHOST_BIN="/opt/miniGhost/ref/miniGhost.x"
MPIRUN_BIN="mpirun"

WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/minighost-test.XXXXXX")"
trap 'rm -rf "${WORKDIR}"' EXIT

test_version() {
    local stdout_file="${WORKDIR}/version.stdout"
    local stderr_file="${WORKDIR}/version.stderr"
    local yaml_file="${WORKDIR}/results.yaml"
    local ver_line ver yaml_ver rc

    # A small 2-rank problem: rank 0 emits the report header containing the
    # "miniGhost version" line (MG_VERSION constant) and writes results.yaml.
    if ( cd "${WORKDIR}" && \
         "${MPIRUN_BIN}" --allow-run-as-root -np 2 "${MINIGHOST_BIN}" \
             --nx 10 --ny 10 --nz 10 --num_vars 2 --num_tsteps 2 \
             --stencil 21 --report_perf 1 \
             >"${stdout_file}" 2>"${stderr_file}" ); then
        :
    else
        rc=$?
        echo "FAIL: miniGhost version probe exited ${rc}"
        return 1
    fi

    ver_line="$(grep -E 'miniGhost version[[:space:]]+[0-9]+\.[0-9]+\.[0-9]+' "${stdout_file}" | head -n1)"
    if [ -z "${ver_line}" ]; then
        echo "FAIL: no well-formed 'miniGhost version X.Y.Z' line in report output"
        return 1
    fi

    ver="$(printf '%s\n' "${ver_line}" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1)"
    if [ -z "${ver}" ]; then
        echo "FAIL: could not parse version from report output"
        return 1
    fi

    yaml_ver="$(grep -E '^[[:space:]]*version:[0-9]+\.[0-9]+\.[0-9]+' "${yaml_file}" 2>/dev/null \
        | head -n1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+')"
    if [ -z "${yaml_ver}" ]; then
        echo "FAIL: results.yaml is missing a numeric version field"
        return 1
    fi

    if [ "${ver}" != "${yaml_ver}" ]; then
        echo "FAIL: report version ${ver} does not match results.yaml version ${yaml_ver}"
        return 1
    fi

    echo "PASS: miniGhost reports self-consistent version ${ver} (upstream evidence ${EXPECTED_VERSION})"
    return 0
}

test_mpi_run() {
    local stdout_file="${WORKDIR}/run.stdout"
    local stderr_file="${WORKDIR}/run.stderr"
    local yaml_file="${WORKDIR}/results.yaml"
    local rc

    # Real 4-rank BSPMA halo exchange with a 2D 5-point stencil and a global
    # reduction (percent_sum=100). On success rank 0 writes a machine-readable
    # results.yaml summary, which we assert against.
    if ( cd "${WORKDIR}" && \
         "${MPIRUN_BIN}" --allow-run-as-root -np 4 "${MINIGHOST_BIN}" \
             --nx 40 --ny 40 --nz 40 --num_vars 5 --num_tsteps 20 \
             --stencil 21 --percent_sum 100 \
             >"${stdout_file}" 2>"${stderr_file}" ); then
        :
    else
        rc=$?
        echo "FAIL: miniGhost 4-rank run exited ${rc}"
        return 1
    fi

    if ! grep -q 'Mantevo miniapp MiniGhost experiment' "${stdout_file}"; then
        echo "FAIL: miniGhost header banner not found on stdout"
        return 1
    fi

    if [ ! -s "${yaml_file}" ]; then
        echo "FAIL: results.yaml not produced by run"
        return 1
    fi

    if ! grep -q 'Computation: 5-point difference stencil on a 2D grid (STENCIL_2D5PT)' "${yaml_file}"; then
        echo "FAIL: expected STENCIL_2D5PT computation in results.yaml"
        return 1
    fi

    if ! grep -q 'Comm_strategy: full message aggregation (COMM_METHOD_BSPMA)' "${yaml_file}"; then
        echo "FAIL: expected COMM_METHOD_BSPMA in results.yaml"
        return 1
    fi

    if ! grep -q 'Scaling: weak' "${yaml_file}"; then
        echo "FAIL: expected weak scaling in results.yaml"
        return 1
    fi

    if ! grep -qE 'processes:[[:space:]]+4[[:space:]]*$' "${yaml_file}"; then
        echo "FAIL: expected 4 MPI processes in results.yaml"
        grep -E 'processes:' "${yaml_file}" >&2 2>/dev/null || true
        return 1
    fi

    if ! grep -qE 'Time_steps:[[:space:]]+20[[:space:]]*$' "${yaml_file}"; then
        echo "FAIL: expected 20 time steps in results.yaml"
        return 1
    fi

    echo "PASS: 4-rank MPI halo-exchange run completed (BSPMA + 2D5PT + global sum)"
    return 0
}

main() {
    local failures=0

    test_version || failures=$((failures + 1))
    test_mpi_run || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
