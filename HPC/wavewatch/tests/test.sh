#!/bin/bash
# KunpengTest: version-evidence=upstream
: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
#
# WAVEWATCH III (WW3) is built in this image from NOAA-EMC/WW3 source
# (Dockerfile: w3_setup -c Gnu -s NCEP_st4, switch DIST MPI PR3 UQ ST4 ...).
# The final image ships the eight Fortran executables in /usr/local/bin and
# removes the source tree, so there is no `--version` flag, no package
# metadata, and no accessible build identifier to compare against. The
# binaries do report an internal model version constant WWVER='6.07'
# (model/ftn/w3initmd.ftn) that intentionally omits the release patch level,
# so it cannot be compared to the 6.07.1 image tag. The image tag/version is
# therefore verified by the pipeline against the upstream release tag/commit
# (NOAA-EMC/WW3 6.07.1) rather than from inside the image. This test performs
# only real functional assertions.

# The WW3 executables are MPI-linked (DIST MPI switch, linked via mpif90).
# Allow OpenMPI to initialise when the CI container runs as UID 0.
export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Grid preprocessor input reproduced from upstream regtest ww3_ts1
# (NOAA-EMC/WW3 6.07.1, regtests/ww3_ts1/input/ww3_grid.inp): a 3x3
# homogeneous 1-point-per-cell deep-water grid with no propagation and the
# ST4 source term package selected at build time.
write_grid_input() {
    cat > "${1}/ww3_grid.inp" <<'GRID_EOF'
$ WAVEWATCH III Grid preprocessor input file
$ ------------------------------------------
  'HOMOGENEOUS SOURCE TERM TEST  '
$
   1.10  0.0485  36  24  0.
$  1.07  0.042  40  36  0.
$
   F F F F F T
$ 900.  900.  900.  5.
  900.  900.  900. 15.
$ 900.  900.  900. 60.
$
$ &MISC  XP = 0.025 /
$ &FLX3  CDMAX = 2.5E-3, CTYPE = 1 /
$ &SLN1  RFPM = 1.0 RFHF = 0.33 /
  &MISC  XP = 0.075 /
END OF NAMELISTS
$
  'RECT' T 'NONE'
   3   3
   1.  1.  1.E-2
  -1. -1.  1.E-2
$
  -5. 5.75  10  -2500. 3 1 '(....)' 'UNIT' 'input'
$
   1  1  1
   1  1  1
   1  1  1
$
  10  1 1 '(....)' 'PART' 'input'
$
   0  0  F
   0  0  F
   0  0
$
   0. 0. 0. 0.  0
GRID_EOF
}

# Shell (wave model) input reproduced from upstream regtest ww3_ts1
# (NOAA-EMC/WW3 6.07.1, regtests/ww3_ts1/input/ww3_shel.inp): a 36-hour
# wind-forced source term integration started from a cold (calm) state.
write_shel_input() {
    cat > "${1}/ww3_shel.inp" <<'SHEL_EOF'
$ WAVEWATCH III shell input file
$ ------------------------------
   F T
   F T
   T T
   F
   F
   F
   F
$
   19680606 000000
   19680607 120000
$
   1
$
   19680606 000000   3600  19680618 000000
$
N
$
DPT WND MSS MSD ICE HS MSS FAW WCC WCF WCH WCM FOC TAW CHA FWS WBT
$
   19680606 000000     60  19680618 000000
     0.0   0.0  'The_point'
     0.0   0.0  'STOPSTRING'
   19680607 000000      0  19680608 000000
   19680607 000000      0  19680608 000000
   19680606 000000      0  19680608 000000
   19680606 000000      0  19680608 000000
$
   'WND' 19680606 000000   12.   270.  0.
   'WND' 19680606 060000   12.   180.  0.
   'WND' 19680606 120000   12.   135.  0.
   'WND' 19680606 180000   12.   90.  0.
   'WND' 19680607 000000   12.   45.  0.
   'CUR' 19680606 000000    2.    90.  0.
   'STP'
SHEL_EOF
}

test_binaries() {
    local bin missing=0
    for bin in ww3_shel ww3_grid ww3_prep ww3_outf ww3_outp ww3_prnc ww3_ounf ww3_ounp; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            missing=$((missing + 1))
        fi
    done
    if [ "${missing}" -ne 0 ]; then
        echo "FAIL: ${missing}/8 WAVEWATCH III executables missing from PATH"
        return 1
    fi
    echo "PASS: all 8 WAVEWATCH III executables installed in /usr/local/bin"
}

test_grid_generation() {
    local d out rc

    if ! command -v ww3_grid >/dev/null 2>&1; then
        echo "FATAL: ww3_grid not found in PATH"
        return 1
    fi

    d="${WORKDIR}/grid"
    mkdir -p "${d}"
    write_grid_input "${d}"

    out="$(cd "${d}" && ww3_grid 2>&1)"; rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: ww3_grid exited with code ${rc}"
        printf '%s\n' "${out}" | tail -n 25 >&2
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -q "End of program"; then
        echo "FAIL: ww3_grid did not report successful completion"
        printf '%s\n' "${out}" | tail -n 25 >&2
        return 1
    fi
    if [ ! -s "${d}/mod_def.ww3" ]; then
        echo "FAIL: ww3_grid did not write mod_def.ww3"
        return 1
    fi

    echo "PASS: ww3_grid generated model definition file mod_def.ww3"
}

test_model_run() {
    local d out rc

    if ! command -v ww3_shel >/dev/null 2>&1; then
        echo "FATAL: ww3_shel not found in PATH"
        return 1
    fi

    d="${WORKDIR}/shel"
    mkdir -p "${d}"
    write_grid_input "${d}"
    write_shel_input "${d}"

    if ! (cd "${d}" && ww3_grid >/dev/null 2>&1); then
        echo "FAIL: ww3_grid (prerequisite for ww3_shel) failed"
        return 1
    fi
    if [ ! -s "${d}/mod_def.ww3" ]; then
        echo "FAIL: prerequisite mod_def.ww3 was not produced"
        return 1
    fi

    out="$(cd "${d}" && ww3_shel 2>&1)"; rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: ww3_shel exited with code ${rc}"
        printf '%s\n' "${out}" | tail -n 25 >&2
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -q "End of program"; then
        echo "FAIL: ww3_shel did not report successful completion"
        printf '%s\n' "${out}" | tail -n 25 >&2
        return 1
    fi

    echo "PASS: ww3_shel completed a 36-hour wind-forced source term run"
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/wavewatch-test.XXXXXX")"

    test_binaries        || failures=$((failures + 1))
    test_grid_generation || failures=$((failures + 1))
    test_model_run       || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
