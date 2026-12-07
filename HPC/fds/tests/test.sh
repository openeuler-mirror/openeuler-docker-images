#!/bin/bash
# Functional test for the FDS (Fire Dynamics Simulator) openEuler image.
#
# The final image only keeps the installed solver under /opt/fds; the compiler
# toolchain from the build stage is gone.  Every check below therefore runs the
# installed binary and never tries to compile anything.
#
# Version evidence: FDS writes its own revision with `fds -v` (Source/read.f90,
# SUBROUTINE VERSION_INFO), and reports the same revision in the simulation
# summary.  The revision embeds the upstream release tag as GITHASH_PP
# (CMakeLists.txt), so the version can be parsed and compared exactly with the
# EXPECTED_VERSION injected by the pipeline.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

FDS_BIN="fds"
MPIRUN_BIN="mpirun"
RUN_TIMEOUT=120
RUN_PID=""
WORKDIR=""

# CMake installs to /opt/fds (see the image Dockerfile).  SUNDIALS is built by
# CMake FetchContent and installed below /opt/fds/lib64, while the image's
# LD_LIBRARY_PATH only names OpenMPI, so add the FDS library directory before
# starting the solver.
FDS_LIBDIR=""
for _d in /opt/fds/lib64 /opt/fds/lib; do
    if [ -d "${_d}" ]; then
        FDS_LIBDIR="${_d}"
        break
    fi
done
if [ -n "${FDS_LIBDIR}" ]; then
    export LD_LIBRARY_PATH="${FDS_LIBDIR}:/usr/lib64/openmpi/lib:${LD_LIBRARY_PATH:-}"
else
    export LD_LIBRARY_PATH="/usr/lib64/openmpi/lib:${LD_LIBRARY_PATH:-}"
fi

# One OpenMP thread keeps the tiny test case deterministic and avoids
# oversubscription on small CI workers.
export OMP_NUM_THREADS=1
# The container runs as root; OpenMPI refuses that unless told otherwise.
export OMPI_ALLOW_RUN_AS_ROOT=1
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1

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

# Run a command from inside WORKDIR, because FDS writes its output files into
# the current directory.  The child is bounded by a polling counter so the test
# never depends on the external `timeout` tool.
run_fds() {
    local label="$1"
    shift
    local rc count

    ( cd "${WORKDIR}" && exec "$@" ) \
        >"${WORKDIR}/${label}.stdout" 2>"${WORKDIR}/${label}.stderr" &
    RUN_PID=$!

    count=0
    while kill -0 "${RUN_PID}" 2>/dev/null; do
        if [ "${count}" -ge "${RUN_TIMEOUT}" ]; then
            kill "${RUN_PID}" 2>/dev/null
            wait "${RUN_PID}" 2>/dev/null
            RUN_PID=""
            printf 'diagnostic: %s exceeded %ss and was killed\n' \
                "${label}" "${RUN_TIMEOUT}" >&2
            return 124
        fi
        sleep 1
        count=$((count + 1))
    done

    wait "${RUN_PID}"
    rc=$?
    RUN_PID=""
    return "${rc}"
}

test_version() {
    local out rev_line rev ver

    if ! command -v "${FDS_BIN}" >/dev/null 2>&1; then
        echo "FAIL: ${FDS_BIN} not found in PATH"
        return 1
    fi

    out="$("${FDS_BIN}" -v 2>&1 || true)"
    rev_line="$(printf '%s\n' "${out}" | grep -m1 '^FDS revision[[:space:]]*:' || true)"
    if [ -z "${rev_line}" ]; then
        echo "FAIL: fds -v did not report an FDS revision"
        printf '%s\n' "${out}" >&2
        return 1
    fi

    rev="$(printf '%s\n' "${rev_line}" \
        | sed -E 's/^FDS revision[[:space:]]*:[[:space:]]*//; s/[[:space:]]+$//')"
    case "${rev}" in
        FDS-*) ;;
        *)
            echo "FAIL: unexpected FDS revision format: ${rev}"
            return 1
            ;;
    esac

    ver="$(printf '%s\n' "${rev}" \
        | sed -E 's/^FDS-([0-9]+\.[0-9]+\.[0-9]+).*/\1/')"
    if [ "${ver}" != "${EXPECTED_VERSION}" ]; then
        echo "FAIL: version mismatch: expected=${EXPECTED_VERSION} actual=${ver} (revision ${rev})"
        return 1
    fi

    echo "PASS: exact FDS version ${ver} (revision ${rev})"
    return 0
}

test_serial_simulation() {
    local rc last_temp last_hrr

    cat > "${WORKDIR}/fds_smoke.fds" <<'FDS_INPUT'
&HEAD CHID='fds_smoke', TITLE='Kunpeng FDS smoke test' /
&MESH IJK=8,8,8, XB=0.0,1.0,0.0,1.0,0.0,1.0 /
&TIME T_END=0.5 /
&DUMP DT_DEVC=0.1, DT_HRR=0.1 /
&REAC FUEL='PROPANE' /
&SURF ID='FIRE', HRRPUA=500.0 /
&OBST XB=0.4,0.6,0.4,0.6,0.0,0.1, SURF_ID='FIRE' /
&DEVC ID='TEMP', XYZ=0.5,0.5,0.5, QUANTITY='TEMPERATURE' /
&TAIL /
FDS_INPUT

    run_fds serial "${FDS_BIN}" fds_smoke.fds
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: serial FDS run failed (rc=${rc})"
        tail -n 15 "${WORKDIR}/serial.stderr" >&2 2>/dev/null || true
        return 1
    fi

    if ! grep -q 'STOP: FDS completed successfully (CHID: fds_smoke)' \
        "${WORKDIR}/serial.stderr"; then
        echo "FAIL: serial FDS run did not report successful completion"
        return 1
    fi

    if [ ! -s "${WORKDIR}/fds_smoke.out" ] || \
       ! grep -q 'STOP: FDS completed successfully (CHID: fds_smoke)' \
            "${WORKDIR}/fds_smoke.out"; then
        echo "FAIL: serial FDS .out summary is missing or incomplete"
        return 1
    fi

    if ! grep -q '^Time,TEMP$' "${WORKDIR}/fds_smoke_devc.csv"; then
        echo "FAIL: serial FDS device CSV lacks the TEMP column"
        return 1
    fi
    if [ "$(grep -c '^ ' "${WORKDIR}/fds_smoke_devc.csv")" -lt 2 ]; then
        echo "FAIL: serial FDS device CSV has too few samples"
        return 1
    fi

    last_temp="$(awk -F, 'NR>2 {v=$2; gsub(/ /,"",v); last=v} END {print last}' \
        "${WORKDIR}/fds_smoke_devc.csv")"
    if ! awk -v t="${last_temp}" 'BEGIN {exit !(t+0 > 20.0)}'; then
        echo "FAIL: serial FDS temperature did not rise above ambient (${last_temp})"
        return 1
    fi

    last_hrr="$(awk -F, 'NR>2 {v=$2; gsub(/ /,"",v); last=v} END {print last}' \
        "${WORKDIR}/fds_smoke_hrr.csv")"
    if ! awk -v h="${last_hrr}" 'BEGIN {exit !(h+0 > 0.0)}'; then
        echo "FAIL: serial FDS reported no heat release (${last_hrr})"
        return 1
    fi

    echo "PASS: serial FDS simulation wrote combustion output (TEMP ${last_temp} C, HRR ${last_hrr} kW)"
    return 0
}

test_mpi_parallel() {
    local rc

    if ! command -v "${MPIRUN_BIN}" >/dev/null 2>&1; then
        echo "FAIL: ${MPIRUN_BIN} not found in PATH"
        return 1
    fi

    cat > "${WORKDIR}/fds_mpi.fds" <<'FDS_INPUT'
&HEAD CHID='fds_mpi', TITLE='Kunpeng FDS MPI test' /
&MISC RADIATION=.FALSE. /
&MESH ID='MESH1', IJK=4,4,4, XB=0.0,0.5,0.0,1.0,0.0,1.0 /
&MESH ID='MESH2', IJK=4,4,4, XB=0.5,1.0,0.0,1.0,0.0,1.0 /
&TIME T_END=0.5 /
&DUMP DT_DEVC=0.1, DT_HRR=0.1 /
&REAC FUEL='PROPANE' /
&SURF ID='FIRE', HRRPUA=500.0 /
&OBST XB=0.7,0.9,0.4,0.6,0.0,0.1, SURF_ID='FIRE' /
&DEVC ID='TEMP', XYZ=0.75,0.5,0.5, QUANTITY='TEMPERATURE' /
&TAIL /
FDS_INPUT

    run_fds mpi "${MPIRUN_BIN}" --oversubscribe -np 2 "${FDS_BIN}" fds_mpi.fds
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: 2-rank MPI FDS run failed (rc=${rc})"
        tail -n 15 "${WORKDIR}/mpi.stderr" >&2 2>/dev/null || true
        return 1
    fi

    if ! grep -q 'STOP: FDS completed successfully (CHID: fds_mpi)' \
        "${WORKDIR}/mpi.stderr"; then
        echo "FAIL: 2-rank MPI FDS run did not report successful completion"
        return 1
    fi

    if ! grep -Eq 'Number of MPI Processes:[[:space:]]*2' \
        "${WORKDIR}/fds_mpi.out"; then
        echo "FAIL: 2-rank MPI run did not report two MPI processes"
        return 1
    fi

    if ! grep -q '^Time,TEMP$' "${WORKDIR}/fds_mpi_devc.csv"; then
        echo "FAIL: MPI FDS device CSV lacks the TEMP column"
        return 1
    fi
    if [ "$(grep -c '^ ' "${WORKDIR}/fds_mpi_devc.csv")" -lt 2 ]; then
        echo "FAIL: MPI FDS device CSV has too few samples"
        return 1
    fi

    echo "PASS: 2-rank MPI FDS simulation completed and wrote device output"
    return 0
}

main() {
    local failures=0

    if ! command -v "${FDS_BIN}" >/dev/null 2>&1; then
        echo "FATAL: ${FDS_BIN} not found in PATH" >&2
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/fds-test.XXXXXX")" || {
        echo "FATAL: unable to create temporary directory" >&2
        return 1
    }

    test_version || failures=$((failures + 1))
    test_serial_simulation || failures=$((failures + 1))
    test_mpi_parallel || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
