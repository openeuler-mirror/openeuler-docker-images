#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# SPECFEM3D_Cartesian is an MPI spectral-element seismic-wave solver. The
# openEuler image ships the compiled binaries under /opt/specfem3d/bin (on
# PATH) together with the EXAMPLES/ tree. We exercise the smallest shipped
# internal-mesher example (regular_element_mesh): xmeshfem3D generates the
# mesh and the databases, xgenerate_databases finalizes the solver databases,
# and xspecfem3D runs the time-domain simulation and writes seismograms.

# openmpi refuses to run as root unless these are set; the Dockerfile also sets
# them, this keeps the test independent of how the container is launched.
export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

WORKDIR=""
cleanup() {
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/specfem3d-test.XXXXXX")"

# Locate the shipped example data relative to the installed binaries.
SPECFEM_BIN="$(command -v xmeshfem3D 2>/dev/null || true)"
SPECFEM_ROOT=""
if [ -n "${SPECFEM_BIN}" ]; then
    SPECFEM_ROOT="$(dirname "$(dirname "${SPECFEM_BIN}")")"
fi
EXAMPLE_DATA="${SPECFEM_ROOT}/EXAMPLES/applications/meshfem3D_examples/regular_element_mesh/DATA"

# RUN_RC/RUN_OUT/RUN_ERR are set by run_bounded.
RUN_RC=0
RUN_OUT=""
RUN_ERR=""

# run_bounded <label> <max_iter> <cmd...>
#
# Runs <cmd...> in the background and polls with `kill -0` (up to max_iter
# seconds) so a hung run cannot block the CI forever. stdout/stderr are
# captured into ${WORKDIR}/<label>.out and ${WORKDIR}/<label>.err. Sets RUN_RC
# (124 on timeout) and RUN_OUT/RUN_ERR. The command is run in the current
# working directory, which the caller points at a prepared run directory.
run_bounded() {
    local label="$1"; shift
    local max_iter="$1"; shift
    local pid i

    RUN_OUT="${WORKDIR}/${label}.out"
    RUN_ERR="${WORKDIR}/${label}.err"

    "$@" >"${RUN_OUT}" 2>"${RUN_ERR}" &
    pid=$!
    i=0
    while kill -0 "${pid}" 2>/dev/null; do
        i=$((i + 1))
        if [ "${i}" -ge "${max_iter}" ]; then
            kill "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null
            RUN_RC=124
            return 1
        fi
        sleep 1
    done
    wait "${pid}"
    RUN_RC=$?
    [ "${RUN_RC}" -eq 0 ]
}

# setup_run <name> -> prints the run directory
#
# Copies the shipped example DATA/ tree into a fresh per-test directory and
# creates the OUTPUT_FILES/ and DATABASES_MPI/ directories the binaries write
# into. SPECFEM3D reads DATA/Par_file, DATA/CMTSOLUTION, DATA/STATIONS and
# DATA/meshfem3D_files/* relative to the current working directory.
setup_run() {
    local name="$1"
    local dir="${WORKDIR}/${name}"

    mkdir -p "${dir}"
    cp -r "${EXAMPLE_DATA}" "${dir}/DATA"
    mkdir -p "${dir}/OUTPUT_FILES" "${dir}/DATABASES_MPI"
    printf '%s\n' "${dir}"
}

test_version() {
    local dir vline token version

    if [ ! -d "${EXAMPLE_DATA}" ]; then
        printf 'FAIL: example data not found: %s\n' "${EXAMPLE_DATA}"
        return 1
    fi
    if ! command -v xmeshfem3D >/dev/null 2>&1; then
        printf 'FAIL: xmeshfem3D not found in PATH\n'
        return 1
    fi

    dir="$(setup_run version)"
    cd "${dir}" || { printf 'FAIL: cannot enter work directory\n'; return 1; }

    # xmeshfem3D prints the embedded git package version to
    # OUTPUT_FILES/output_meshfem3D.txt before doing any meshing work.
    if ! run_bounded version_mesh 300 xmeshfem3D; then
        printf 'FAIL: xmeshfem3D exited %s\n' "${RUN_RC}"
        return 1
    fi

    vline="$(grep 'Running Git package version of the code:' \
        "${dir}/OUTPUT_FILES/output_meshfem3D.txt" 2>/dev/null | head -n1)"
    token="${vline##* }"
    if [ -z "${token}" ]; then
        printf 'FAIL: version line not found in output_meshfem3D.txt\n'
        return 1
    fi

    # Upstream tags the release as v<version> (meta.yml version_prefix: v), so
    # the reported token carries a leading 'v' (e.g. v4.1.1). Strip it and
    # compare the semantic version exactly.
    version="${token#v}"
    if [ "${version}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact version %s\n' "${EXPECTED_VERSION}"
        return 0
    fi

    printf 'FAIL: expected version %s, got %s\n' "${EXPECTED_VERSION}" "${token}"
    return 1
}

test_solve() {
    local dir semd_count

    if [ ! -d "${EXAMPLE_DATA}" ]; then
        printf 'FAIL: example data not found: %s\n' "${EXAMPLE_DATA}"
        return 1
    fi
    for bin in xmeshfem3D xgenerate_databases xspecfem3D; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            printf 'FAIL: %s not found in PATH\n' "${bin}"
            return 1
        fi
    done

    dir="$(setup_run solve)"
    cd "${dir}" || { printf 'FAIL: cannot enter work directory\n'; return 1; }

    if ! run_bounded solve_mesh 300 xmeshfem3D; then
        printf 'FAIL: xmeshfem3D exited %s\n' "${RUN_RC}"
        return 1
    fi
    if ! run_bounded solve_db 300 xgenerate_databases; then
        printf 'FAIL: xgenerate_databases exited %s\n' "${RUN_RC}"
        return 1
    fi
    if ! run_bounded solve_solver 600 xspecfem3D; then
        printf 'FAIL: xspecfem3D exited %s\n' "${RUN_RC}"
        return 1
    fi

    if ! grep -q 'End of the simulation' \
        "${dir}/OUTPUT_FILES/output_solver.txt" 2>/dev/null; then
        printf 'FAIL: solver did not report "End of the simulation"\n'
        return 1
    fi

    # The forward run saves ASCII displacement seismograms (one *.semd per
    # station/component) into OUTPUT_FILES/.
    semd_count="$(find "${dir}/OUTPUT_FILES" -maxdepth 1 -name '*.semd' \
        -type f -size +0c 2>/dev/null | wc -l | tr -d '[:space:]')"
    if [ "${semd_count}" -gt 0 ]; then
        printf 'PASS: forward simulation produced %s displacement seismogram(s)\n' "${semd_count}"
        return 0
    fi

    printf 'FAIL: no non-empty .semd seismograms produced\n'
    return 1
}

main() {
    local failures=0

    test_version || failures=$((failures + 1))
    test_solve   || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi

    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
