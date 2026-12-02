#!/bin/bash
#
# KunpengTest functional test for SWMM (Stormwater Management Model).
#
# CI runs this script inside the image with `--entrypoint bash`, so no SWMM
# process or shell state is inherited. The image is built from the upstream
# source (https://github.com/USEPA/Stormwater-Management-Model, tag v5.2.4)
# and the upstream CMake project installs the `runswmm` command-line solver.
# `runswmm --version` is the application's own version report (swmm_getVersion
# from src/solver/swmm5.c -> VERSION in src/solver/consts.h), so it is compared
# exactly against EXPECTED_VERSION.
#
# The Dockerfile deletes the CMake build tree (`rm -rf /opt/swmm/build`) but
# keeps the source tree and the gcc/g++/make/cmake toolchain. Therefore the
# solver is looked up in the documented install locations first, and if it is
# absent the test builds the shipped source into a private temp directory and
# exercises that binary. No upstream source file is modified.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

RUNSWMM=""
WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

ensure_workdir() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        return 0
    fi
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/swmm-test.XXXXXX")" || return 1
    return 0
}

# A candidate is usable when it is executable and answers --version.
runswmm_usable() {
    local bin="$1"
    [ -n "${bin}" ] && [ -x "${bin}" ] || return 1
    "${bin}" --version >/dev/null 2>&1
}

# Build the SWMM solver from the source tree shipped in the image. The
# Dockerfile keeps /opt/swmm (only .git and the build directory are removed),
# so this uses the same upstream CMake project as the image build.
build_runswmm() {
    local src="/opt/swmm" copy bdir jobs candidate

    [ -f "${src}/CMakeLists.txt" ] || return 1
    command -v cmake >/dev/null 2>&1 || return 1
    command -v make  >/dev/null 2>&1 || return 1
    command -v gcc   >/dev/null 2>&1 || return 1
    command -v g++   >/dev/null 2>&1 || return 1

    ensure_workdir || return 1
    copy="${WORKDIR}/src"
    bdir="${WORKDIR}/build"
    jobs="$(nproc 2>/dev/null || echo 2)"

    # Copy the source tree first: the upstream CMake project writes a generated
    # export header back into src/outfile/include, so building in a private
    # copy keeps the image's /opt/swmm tree untouched.
    if ! cp -a "${src}" "${copy}" >/dev/null 2>&1; then
        return 1
    fi

    if ! cmake -S "${copy}" -B "${bdir}" \
            -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTS=OFF \
            >"${WORKDIR}/build.log" 2>&1; then
        return 1
    fi
    if ! cmake --build "${bdir}" -j "${jobs}" >>"${WORKDIR}/build.log" 2>&1; then
        return 1
    fi

    for candidate in "${bdir}/src/run/runswmm" "${bdir}/bin/runswmm"; do
        if runswmm_usable "${candidate}"; then
            RUNSWMM="${candidate}"
            return 0
        fi
    done
    return 1
}

resolve_runswmm() {
    local candidate

    if command -v runswmm >/dev/null 2>&1; then
        candidate="$(command -v runswmm)"
        if runswmm_usable "${candidate}"; then
            RUNSWMM="${candidate}"
            return 0
        fi
    fi

    for candidate in \
        /opt/swmm/build/install/bin/runswmm \
        /usr/local/bin/runswmm \
        /opt/swmm/build/bin/runswmm \
        /opt/swmm/build/src/run/runswmm; do
        if runswmm_usable "${candidate}"; then
            RUNSWMM="${candidate}"
            return 0
        fi
    done

    for candidate in /opt/swmm/*/bin/runswmm /opt/swmm/*/*/bin/runswmm; do
        if runswmm_usable "${candidate}"; then
            RUNSWMM="${candidate}"
            return 0
        fi
    done

    build_runswmm && return 0
    return 1
}

test_binary() {
    if ! resolve_runswmm; then
        printf 'FAIL: runswmm solver not found and could not be built from /opt/swmm\n' >&2
        return 1
    fi
    printf 'PASS: runswmm solver available at %s\n' "${RUNSWMM}"
}

test_version() {
    local out rc clean

    if [ -z "${RUNSWMM}" ]; then
        printf 'FAIL: runswmm unavailable, cannot query version\n' >&2
        return 1
    fi

    out="$("${RUNSWMM}" --version 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: runswmm --version exited %s\n' "${rc}" >&2
        return 1
    fi

    clean="$(printf '%s' "${out}" | tr -d '[:space:]')"
    if [ "${clean}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact SWMM version %s\n' "${clean}"
        return 0
    fi

    printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
        "${EXPECTED_VERSION}" "${clean}" >&2
    return 1
}

# Minimal SWMM 5 model: one subcatchment draining to a junction, then through
# a storage node and two conduits to a free outfall. A 10-hour rainfall series
# produces non-zero runoff, so the report's continuity tables carry real
# numbers. Sections/format follow the SWMM 5 reference manual.
write_model() {
    local inp="$1"

    cat > "${inp}" <<'INP_EOF'
[TITLE]
SWMM KunpengTest functional model

[OPTIONS]
FLOW_UNITS           CMS
INFILTRATION         MODIFIED_GREEN_AMPT
FLOW_ROUTING         KINWAVE
LINK_OFFSETS         DEPTH
MIN_SLOPE            0
ALLOW_PONDING        NO
SKIP_STEADY_STATE    NO

START_DATE           08/17/2017
START_TIME           00:00:00
REPORT_START_DATE    08/17/2017
REPORT_START_TIME    00:00:00
END_DATE             08/17/2017
END_TIME             12:00:00
SWEEP_START          01/01
SWEEP_END            12/31
DRY_DAYS             0
REPORT_STEP          00:01:00
WET_STEP             00:01:00
DRY_STEP             00:01:00
ROUTING_STEP         00:01:00

INERTIAL_DAMPING     PARTIAL
NORMAL_FLOW_LIMITED  BOTH
FORCE_MAIN_EQUATION  H-W
VARIABLE_STEP        0.75
LENGTHENING_STEP     0
MIN_SURFAREA         1.14
MAX_TRIALS           8
HEAD_TOLERANCE       0.0015
SYS_FLOW_TOL         5
LAT_FLOW_TOL         5
MINIMUM_STEP         0.5
THREADS              1

[EVAPORATION]
CONSTANT         0.0
DRY_ONLY         NO

[RAINGAGES]
Gage1            INTENSITY 1:00     1.0      TIMESERIES test_rainfall

[SUBCATCHMENTS]
S2               Gage1            J1               40       50       400      0.5      0

[SUBAREAS]
S2               0.01       0.1        0.05       0.05       25         OUTLET

[INFILTRATION]
S2               3.5        0.5        0.25

[JUNCTIONS]
J1               100        0          0          0          0

[OUTFALLS]
Out1             90         FREE                        NO

[STORAGE]
S1               95       30         0          FUNCTIONAL 1200      0         0        0        0       0

[CONDUITS]
C2               J1               S1               400        0.01       0          0          0          0
C3               S1               Out1             400        0.01       0          0          0          0

[XSECTIONS]
C2               CIRCULAR     3                0          0          0          1
C3               CIRCULAR     3                0          0          0          1

[DWF]
J1               FLOW             1.0        "" ""

[TIMESERIES]
test_rainfall               01:00:00   1.0
test_rainfall               02:00:00   1.0
test_rainfall               03:00:00   1.0
test_rainfall               04:00:00   1.0
test_rainfall               05:00:00   1.0
test_rainfall               06:00:00   1.0
test_rainfall               07:00:00   1.0
test_rainfall               08:00:00   1.0
test_rainfall               09:00:00   1.0
test_rainfall               10:00:00   1.0

[REPORT]
INPUT      NO
CONTROLS   NO
SUBCATCHMENTS ALL
NODES ALL
LINKS ALL
INP_EOF
}

test_simulation() {
    local rc size

    if [ -z "${RUNSWMM}" ]; then
        printf 'FAIL: runswmm unavailable, cannot run simulation\n' >&2
        return 1
    fi
    if ! ensure_workdir; then
        printf 'FAIL: cannot create temporary work directory\n' >&2
        return 1
    fi

    write_model "${WORKDIR}/model.inp"

    ( cd "${WORKDIR}" && \
      "${RUNSWMM}" model.inp model.rpt model.out ) \
        >"${WORKDIR}/run.log" 2>&1
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: SWMM simulation exited %s\n' "${rc}" >&2
        return 1
    fi

    if [ ! -s "${WORKDIR}/model.rpt" ]; then
        printf 'FAIL: SWMM report file was not produced\n' >&2
        return 1
    fi

    if ! grep -q 'EPA STORM WATER MANAGEMENT MODEL - VERSION 5.2' "${WORKDIR}/model.rpt"; then
        printf 'FAIL: report is missing the SWMM version banner\n' >&2
        return 1
    fi

    if ! grep -q 'Runoff Quantity Continuity' "${WORKDIR}/model.rpt"; then
        printf 'FAIL: report is missing the runoff continuity table\n' >&2
        return 1
    fi

    if ! grep -q 'Flow Routing Continuity' "${WORKDIR}/model.rpt"; then
        printf 'FAIL: report is missing the flow routing continuity table\n' >&2
        return 1
    fi

    if grep -Eq 'ERROR [0-9]+:' "${WORKDIR}/model.rpt"; then
        printf 'FAIL: SWMM report contains an error message\n' >&2
        return 1
    fi

    if ! awk '/Total Precipitation/ { v = $(NF-1) + 0; if (v > 0) ok = 1 } END { exit(ok ? 0 : 1) }' \
            "${WORKDIR}/model.rpt"; then
        printf 'FAIL: runoff continuity reports no precipitation\n' >&2
        return 1
    fi

    if [ ! -s "${WORKDIR}/model.out" ]; then
        printf 'FAIL: SWMM binary output file was not produced\n' >&2
        return 1
    fi
    size="$(wc -c < "${WORKDIR}/model.out")"
    if [ "${size}" -le 100 ]; then
        printf 'FAIL: SWMM binary output file is too small (%s bytes)\n' "${size}" >&2
        return 1
    fi

    printf 'PASS: SWMM simulation ran with non-zero runoff and wrote a %s-byte binary result\n' "${size}"
}

main() {
    local failures=0

    if ! test_binary; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_simulation; then
        failures=$((failures + 1))
    fi

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi

    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"
