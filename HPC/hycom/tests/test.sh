#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# HYCOM 2.3.01 is built from HYCOM/HYCOM-src (Dockerfile checks out tag
# ${VERSION}, builds with config/generic-gnu-relo_mpi and installs the single
# executable /usr/local/bin/hycom).  The source tree is removed from the final
# image, the program has no command-line flags and prints no semantic version,
# so the image version can only be corroborated by the pipeline against the
# upstream release tag/commit.  EXPECTED_VERSION is still required by the
# KunpengTest contract, but no in-image version assertion is possible.
#
# A complete HYCOM simulation needs a case dataset (patch.input, blkdat.input,
# regional.grid/regional.depth, limits and forcing files) which is not shipped
# in this image.  Those inputs must not be invented here, so the functional
# cases exercise the real compiled model startup path instead:
#   hycom.F90 -> HYCOM_Init (mod_hycom.F90) -> xcspmd -> blkdat.
# In xcspmd (mod_xc_mp.h) the RELO build reads ./patch.input; when no case is
# present it reports "xcspmd: error reading patch.input" through xcstop, which
# also prints the timer statistics and "mpi_finalize called on processor N".
# Running both a singleton and a 2-rank MPI job therefore proves that the
# installed binary initialises OpenMPI, enters the HYCOM startup sequence and
# releases every rank cleanly.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

HYCOM_BIN="/usr/local/bin/hycom"
WORKDIR=""
RUN_PID=""

# OpenMPI refuses to run as root unless these are set; the CI container runs as
# UID 0 and launches the test with --entrypoint bash.
export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

cleanup() {
    if [ -n "${RUN_PID}" ] && kill -0 "${RUN_PID}" 2>/dev/null; then
        kill "${RUN_PID}" 2>/dev/null
        wait "${RUN_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

resolve_hycom() {
    if command -v hycom >/dev/null 2>&1; then
        HYCOM_BIN="$(command -v hycom)"
        return 0
    fi
    [ -x "${HYCOM_BIN}" ]
}

# Run a command inside a directory with a bounded 30s wait (no dependency on
# the external `timeout` tool).  stdout+stderr are written to $1 and the
# command's exit status is returned, or 124 when the bound is exceeded.
run_bounded() {
    local outfile="$1" dir="$2"
    shift 2
    local c=0 rc
    ( cd "${dir}" && exec "$@" ) >"${outfile}" 2>&1 &
    RUN_PID=$!
    while kill -0 "${RUN_PID}" 2>/dev/null; do
        if [ "${c}" -ge 30 ]; then
            kill "${RUN_PID}" 2>/dev/null
            wait "${RUN_PID}" 2>/dev/null
            RUN_PID=""
            return 124
        fi
        sleep 1
        c=$((c + 1))
    done
    wait "${RUN_PID}"
    rc=$?
    RUN_PID=""
    return "${rc}"
}

show_relevant() {
    local outfile="$1"
    grep -E 'timer statistics|xcspmd:|mpi_finalize called on processor|STOP \(xcstop\)' \
        "${outfile}" 2>/dev/null | head -n 12 >&2 || true
}

test_binary() {
    local out

    if ! resolve_hycom; then
        echo "FAIL: hycom executable not found in PATH or at ${HYCOM_BIN}"
        return 1
    fi

    # The Dockerfile itself verifies there are no unresolved shared objects;
    # the RELO/MPI build is linked against OpenMPI, so libmpi must be present.
    out="$(ldd "${HYCOM_BIN}" 2>&1 || true)"
    if printf '%s\n' "${out}" | grep -q 'not found'; then
        echo "FAIL: hycom has unresolved shared library dependencies"
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -q 'libmpi'; then
        echo "FAIL: hycom is not linked against the OpenMPI runtime (libmpi)"
        return 1
    fi

    echo "PASS: hycom binary resolves all shared libraries and is linked against OpenMPI"
    return 0
}

test_serial_startup() {
    local dir outfile rc

    if ! resolve_hycom; then
        echo "FAIL: hycom executable not found"
        return 1
    fi

    dir="${WORKDIR}/serial"
    mkdir -p "${dir}" || {
        echo "FAIL: unable to create temporary work directory"
        return 1
    }
    outfile="${dir}/hycom.out"

    run_bounded "${outfile}" "${dir}" "${HYCOM_BIN}"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: hycom startup exited ${rc} (expected a clean xcstop return)"
        show_relevant "${outfile}"
        return 1
    fi
    if ! grep -q 'timer statistics, processor' "${outfile}"; then
        echo "FAIL: hycom did not reach the HYCOM timer/startup stage"
        show_relevant "${outfile}"
        return 1
    fi
    if ! grep -q 'xcspmd: error reading patch.input' "${outfile}"; then
        echo "FAIL: hycom startup did not reach the documented xcspmd/patch.input read stage"
        show_relevant "${outfile}"
        return 1
    fi
    if ! grep -Eq 'mpi_finalize called on processor +1[[:space:]]*$' "${outfile}"; then
        echo "FAIL: hycom singleton did not finalize MPI processor 1"
        show_relevant "${outfile}"
        return 1
    fi

    echo "PASS: hycom singleton initialised MPI/timers, entered xcspmd startup and finalized rank 1"
    return 0
}

test_mpi_two_ranks() {
    local dir outfile rc mpirun_bin

    if ! resolve_hycom; then
        echo "FAIL: hycom executable not found"
        return 1
    fi
    if ! mpirun_bin="$(command -v mpirun 2>/dev/null)"; then
        echo "FAIL: mpirun not found in PATH"
        return 1
    fi

    dir="${WORKDIR}/mpi"
    mkdir -p "${dir}" || {
        echo "FAIL: unable to create temporary work directory"
        return 1
    }
    outfile="${dir}/mpi.out"

    run_bounded "${outfile}" "${dir}" "${mpirun_bin}" -np 2 "${HYCOM_BIN}"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: mpirun -np 2 hycom exited ${rc}"
        show_relevant "${outfile}"
        return 1
    fi
    if ! grep -q 'xcspmd: error reading patch.input' "${outfile}"; then
        echo "FAIL: MPI ranks did not enter the HYCOM xcspmd startup path"
        show_relevant "${outfile}"
        return 1
    fi
    if ! grep -Eq 'mpi_finalize called on processor +1[[:space:]]*$' "${outfile}"; then
        echo "FAIL: MPI rank 1 did not finalize"
        show_relevant "${outfile}"
        return 1
    fi
    if ! grep -Eq 'mpi_finalize called on processor +2[[:space:]]*$' "${outfile}"; then
        echo "FAIL: MPI rank 2 did not finalize"
        show_relevant "${outfile}"
        return 1
    fi

    echo "PASS: mpirun -np 2 launched hycom, both ranks entered startup and finalized cleanly"
    return 0
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/hycom-test.XXXXXX" 2>/dev/null)"
    if [ -z "${WORKDIR}" ] || [ ! -d "${WORKDIR}" ]; then
        echo "FATAL: unable to create a temporary work directory"
        return 1
    fi

    test_binary        || failures=$((failures + 1))
    test_serial_startup || failures=$((failures + 1))
    test_mpi_two_ranks || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
