#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# The Dockerfile clones wrf-model/WRF at tag v${VERSION} into /WRF and builds
# only the em_real executables.  A self-contained functional check uses WRF's
# own idealized quarter-circle-supercell case (test/em_quarter_ss), whose
# namelist.input and input_sounding ship in the upstream WRF repository and
# require no external meteorological data.  `./compile em_quarter_ss` reuses
# the configure.wrf and the object files produced at image build time, then
# creates main/ideal.exe and main/wrf.exe.  ideal.exe builds wrfinput_d01 and
# wrf.exe runs the model and writes a netCDF wrfout file, which is read back
# with ncdump.  The model also prints "WRF V<version> MODEL" and stamps the
# same version into the wrfout TITLE attribute, so the version check comes
# from real program/artifact output rather than from an injected tag.

WRF_ROOT="/WRF"
WRF_CASE="${WRF_ROOT}/test/em_quarter_ss"
COMPILE_LIMIT=900
IDEAL_LIMIT=120
RUN_LIMIT=300
COMPILE_JOBS=2

WORKDIR=""
RUN_DIR=""
RSL_OUT=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Run a command in the background and bound it by polling, because the image
# does not guarantee an external `timeout` binary and WRF has no wall-clock
# limit option.  Returns 124 when the limit is exceeded.
run_with_limit() {
    local limit="$1" logfile="$2"
    shift 2
    local pid count rc

    count=0
    "$@" >"${logfile}" 2>&1 &
    pid=$!
    while kill -0 "${pid}" 2>/dev/null; do
        if [ "${count}" -ge "${limit}" ]; then
            kill "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null
            return 124
        fi
        sleep 1
        count=$((count + 1))
    done
    wait "${pid}"
    rc=$?
    return "${rc}"
}

compile_ideal_case() {
    cd "${WRF_ROOT}" && ./compile -j "${COMPILE_JOBS}" em_quarter_ss
}

run_ideal() {
    cd "${RUN_DIR}" && ./ideal.exe
}

run_wrf() {
    cd "${RUN_DIR}" && ./wrf.exe
}

prepare_simulation() {
    local exe rc

    if [ ! -d "${WRF_ROOT}" ]; then
        echo "FATAL: WRF source tree not found at ${WRF_ROOT}" >&2
        return 1
    fi
    if [ ! -f "${WRF_ROOT}/configure.wrf" ]; then
        echo "FATAL: ${WRF_ROOT}/configure.wrf missing (WRF was not configured at image build time)" >&2
        return 1
    fi
    if [ ! -f "${WRF_CASE}/namelist.input" ] || [ ! -f "${WRF_CASE}/input_sounding" ]; then
        echo "FATAL: em_quarter_ss ideal-case inputs missing under ${WRF_CASE}" >&2
        return 1
    fi
    if ! command -v ncdump >/dev/null 2>&1; then
        echo "FATAL: ncdump not found; cannot read back WRF netCDF output" >&2
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/wrf-test.XXXXXX")" || {
        echo "FATAL: unable to create temporary directory" >&2
        return 1
    }
    RUN_DIR="${WORKDIR}/run"
    mkdir -p "${RUN_DIR}" || {
        echo "FATAL: unable to create run directory" >&2
        return 1
    }
    RSL_OUT="${RUN_DIR}/rsl.out.0000"

    run_with_limit "${COMPILE_LIMIT}" "${WORKDIR}/compile.log" compile_ideal_case
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FATAL: building the em_quarter_ss ideal case failed (rc=${rc})" >&2
        return 1
    fi

    for exe in ideal.exe wrf.exe; do
        if [ ! -x "${WRF_ROOT}/main/${exe}" ]; then
            echo "FATAL: ${WRF_ROOT}/main/${exe} missing after build" >&2
            return 1
        fi
    done

    cp "${WRF_CASE}/namelist.input" "${RUN_DIR}/namelist.input" || {
        echo "FATAL: unable to copy namelist.input" >&2
        return 1
    }
    cp "${WRF_CASE}/input_sounding" "${RUN_DIR}/input_sounding" || {
        echo "FATAL: unable to copy input_sounding" >&2
        return 1
    }
    ln -s "${WRF_ROOT}/main/ideal.exe" "${RUN_DIR}/ideal.exe" || {
        echo "FATAL: unable to link ideal.exe" >&2
        return 1
    }
    ln -s "${WRF_ROOT}/main/wrf.exe" "${RUN_DIR}/wrf.exe" || {
        echo "FATAL: unable to link wrf.exe" >&2
        return 1
    }

    run_with_limit "${IDEAL_LIMIT}" "${WORKDIR}/ideal.log" run_ideal
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FATAL: ideal.exe failed to build the initial conditions (rc=${rc})" >&2
        return 1
    fi
    if [ ! -s "${RUN_DIR}/wrfinput_d01" ]; then
        echo "FATAL: ideal.exe did not produce wrfinput_d01" >&2
        return 1
    fi

    run_with_limit "${RUN_LIMIT}" "${WORKDIR}/wrf.log" run_wrf
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FATAL: wrf.exe exited non-zero (rc=${rc})" >&2
        return 1
    fi
    return 0
}

test_version() {
    local banner actual

    if [ ! -f "${RSL_OUT}" ]; then
        echo "FAIL: WRF run log ${RSL_OUT} not found"
        return 1
    fi

    banner="$(grep -m1 -E '^WRF V.* MODEL$' "${RSL_OUT}" || true)"
    if [ -z "${banner}" ]; then
        echo "FAIL: WRF model version banner not found in run log"
        return 1
    fi

    actual="${banner#WRF V}"
    actual="${actual% MODEL}"
    if [ "${actual}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: WRF model reported version ${actual}"
        return 0
    fi

    echo "FAIL: version mismatch: expected=<${EXPECTED_VERSION}> actual=<${actual}>"
    return 1
}

test_simulation_completed() {
    if grep -qE 'wrf: SUCCESS COMPLETE WRF' "${RSL_OUT}" 2>/dev/null; then
        echo "PASS: idealized supercell simulation completed (SUCCESS COMPLETE WRF)"
        return 0
    fi

    echo "FAIL: model run did not report 'SUCCESS COMPLETE WRF'"
    return 1
}

test_output_readback() {
    local f title times count first last expected_title

    f="$(ls "${RUN_DIR}"/wrfout_d01_* 2>/dev/null | head -n 1)"
    if [ -z "${f}" ] || [ ! -s "${f}" ]; then
        echo "FAIL: no wrfout_d01_* netCDF output file produced"
        return 1
    fi

    expected_title=":TITLE = \" OUTPUT FROM WRF V${EXPECTED_VERSION} MODEL\" ;"
    title="$(ncdump -h "${f}" 2>/dev/null | grep -m1 -F "${expected_title}" || true)"
    if [ -z "${title}" ]; then
        echo "FAIL: wrfout TITLE does not report WRF V${EXPECTED_VERSION}"
        return 1
    fi

    times="$(ncdump -v Times "${f}" 2>/dev/null | sed -n 's/^[[:space:]]*"\([0-9][0-9-]*_[0-9:]*\)".*/\1/p' || true)"
    count="$(printf '%s\n' "${times}" | grep -cE '^[0-9]{4}-' || true)"
    first="$(printf '%s\n' "${times}" | head -n 1)"
    last="$(printf '%s\n' "${times}" | tail -n 1)"
    if [ "${count}" -lt 2 ] || [ -z "${first}" ] || [ "${first}" = "${last}" ]; then
        echo "FAIL: wrfout Times does not show model time advancing (records=${count})"
        return 1
    fi

    echo "PASS: wrfout TITLE reports WRF V${EXPECTED_VERSION}; ${count} time records from ${first} to ${last}"
    return 0
}

main() {
    local failures=0

    if ! prepare_simulation; then
        echo "TESTS_FAILED: simulation setup failed" >&2
        return 1
    fi

    test_version || failures=$((failures + 1))
    test_simulation_completed || failures=$((failures + 1))
    test_output_readback || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)" >&2
    return 1
}

main "$@"
