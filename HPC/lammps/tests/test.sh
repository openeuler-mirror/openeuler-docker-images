#!/bin/bash
# KunpengTest: version-evidence=upstream

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# LAMMPS is built from source (make mpi) and the image CMD is
# `./lmp_mpi -in in.melt`, so the executable is only reachable under
# /opt/lammps-stable_*/src and is run directly as a single MPI rank.
# openmpi restricts launching *via mpirun* as root; these vars keep the test
# independent of the launcher and harmless under mpich.
export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

WORKDIR=""
cleanup() {
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

SRC_DIR=""
LMP_BIN=""

locate_lammps() {
    local candidate
    for candidate in /opt/lammps-stable_*/src/lmp_mpi; do
        if [ -x "${candidate}" ]; then
            LMP_BIN="${candidate}"
            SRC_DIR="$(dirname "${candidate}")"
            return 0
        fi
    done
    return 1
}

test_lammps_present() {
    if ! locate_lammps; then
        echo "FAIL: lmp_mpi executable not found under /opt/lammps-stable_*/src"
        return 1
    fi
    if [ ! -f "${SRC_DIR}/in.melt" ]; then
        echo "FAIL: in.melt input file not found at ${SRC_DIR}/in.melt"
        return 1
    fi
    echo "PASS: lmp_mpi executable and in.melt input present"
    return 0
}

test_melt_simulation() {
    local logfile outfile rc

    if ! locate_lammps; then
        echo "FAIL: lmp_mpi executable not found"
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/lammps-melt.XXXXXX")"
    logfile="${WORKDIR}/melt.log"
    outfile="${WORKDIR}/melt.stdout"

    if ( cd "${WORKDIR}" && "${LMP_BIN}" -in "${SRC_DIR}/in.melt" -log "${logfile}" \
             >"${outfile}" 2>"${WORKDIR}/melt.stderr" ); then
        :
    else
        rc=$?
        echo "FAIL: lmp_mpi -in in.melt exited with status ${rc}"
        return 1
    fi

    if ! grep -q 'LAMMPS (' "${logfile}" "${outfile}" 2>/dev/null; then
        echo "FAIL: LAMMPS banner missing (simulation did not start)"
        return 1
    fi

    if ! grep -q 'Total wall time' "${logfile}" "${outfile}" 2>/dev/null; then
        echo "FAIL: melt run did not complete normally (no 'Total wall time')"
        return 1
    fi

    echo "PASS: Lennard-Jones melt simulation ran to completion with thermodynamic output"
    return 0
}

main() {
    local failures=0

    test_lammps_present || failures=$((failures + 1))
    test_melt_simulation || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
