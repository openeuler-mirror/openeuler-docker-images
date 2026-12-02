#!/bin/bash
# KunpengTest: version-evidence=upstream

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# OpenLB is a C++ source distribution: the release tarball is unpacked and
# compiled inside the image at /home/release-<version>.  No shipped binary
# reports a semantic version (rules.mk hardcodes OLB_RELEASE=1.8r1 for the
# 1.9.0 tree, so the runtime "Version : ..." line echoed by `initialize` is a
# stale build flag, not release evidence).  The version therefore falls back to
# upstream tag / CITATION.cff / artifact evidence that the pipeline verifies
# against gitlab.com/openlb/release/-/tags; this script only asserts that the
# image can actually build and run a real simulation.

OLB_ROOT="/home/release-${EXPECTED_VERSION}"
OLB_EXAMPLE_DIR="${OLB_ROOT}/examples/laminar/cylinder2d"
OLB_BIN="${OLB_EXAMPLE_DIR}/cylinder2d"
OLB_CORE_LIB="${OLB_ROOT}/build/lib/libolbcore.a"
# gnuplot drag data file written synchronously by the simulation (Gnuplot/CSV
# writer: singleton::directories().setOutputDir("./tmp/") in cylinder2d.cpp).
OLB_DRAG_DATA="${OLB_EXAMPLE_DIR}/tmp/gnuplotData/data/drag.dat"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
    if [ -n "${OLB_EXAMPLE_DIR}" ] && [ -d "${OLB_EXAMPLE_DIR}" ]; then
        rm -rf "${OLB_EXAMPLE_DIR}/tmp"
        rm -f  "${OLB_EXAMPLE_DIR}/cylinder2d" \
               "${OLB_EXAMPLE_DIR}/cylinder2d.o" \
               "${OLB_EXAMPLE_DIR}/cylinder2d.d"
    fi
}
trap cleanup EXIT

test_build() {
    local rc log

    if [ ! -d "${OLB_EXAMPLE_DIR}" ] || [ ! -f "${OLB_EXAMPLE_DIR}/Makefile" ]; then
        echo "FAIL: cylinder2d example source not found at ${OLB_EXAMPLE_DIR}"
        return 1
    fi
    if [ ! -f "${OLB_CORE_LIB}" ]; then
        echo "FAIL: prebuilt OpenLB core library not found at ${OLB_CORE_LIB}"
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/openlb-test.XXXXXX")" || {
        echo "FAIL: cannot create temp directory"
        return 1
    }
    log="${WORKDIR}/build.log"

    # examples/laminar/cylinder2d/Makefile: `EXAMPLE=cylinder2d`, default.mk
    # compiles cylinder2d.cpp and links it against the prebuilt libolbcore.a
    # plus the embedded zlib/tinyxml2 built by the image at `make`.
    ( cd "${OLB_EXAMPLE_DIR}" && make >"${log}" 2>&1 )
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: make exited ${rc} while compiling cylinder2d"
        tail -n 25 "${log}" >&2
        return 1
    fi
    if [ ! -x "${OLB_BIN}" ]; then
        echo "FAIL: make did not produce executable ${OLB_BIN}"
        tail -n 25 "${log}" >&2
        return 1
    fi

    echo "PASS: cylinder2d example compiled and linked against libolbcore"
}

test_run() {
    local rc log

    if [ ! -x "${OLB_BIN}" ]; then
        echo "FAIL: cylinder2d binary missing, cannot run simulation"
        return 1
    fi

    log="${WORKDIR}/run.log"

    # cylinder2d.cpp runs the Schafer-Turek steady cylinder-flow benchmark to
    # its configured MAX_PHYS_T and then returns; the drag/lift timeseries is
    # written to tmp/gnuplotData/data/drag.dat every PHYS_STAT_ITER_T step.
    ( cd "${OLB_EXAMPLE_DIR}" && "./cylinder2d" >"${log}" 2>&1 )
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: cylinder2d exited ${rc}"
        tail -n 30 "${log}" >&2
        return 1
    fi
    if [ ! -s "${OLB_DRAG_DATA}" ]; then
        echo "FAIL: simulation did not write drag data (${OLB_DRAG_DATA})"
        tail -n 30 "${log}" >&2
        return 1
    fi

    echo "PASS: cylinder2d simulation completed and wrote gnuplot drag data"
}

main() {
    local failures=0

    test_build || failures=$((failures + 1))
    test_run   || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"