#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# NAMD is a parallel molecular dynamics code. The image builds it from source
# (see Dockerfile) into /opt/namd and runs it as a batch CLI tool:
#   namd3 <configfile>
# (authoritative: NAMD 3.0 User's Guide "Running NAMD", and the release notes'
# "Compiling NAMD" quick test "./namd3 src/alanin"). The version is reported in
# the startup banner "Info: NAMD <version> for <arch>", which is the real
# version output this test compares against EXPECTED_VERSION.

WORKDIR=""
NAMD_BIN=""
ALANIN_DIR=""
CONFIG=""
RUN_LOG=""
RUN_RC=""
NAMD_PID=""
BOOTSTRAPPED=0

cleanup() {
    if [ -n "${NAMD_PID}" ]; then
        kill "${NAMD_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# The Dockerfile builds namd3 into a Linux-<arch>-g++.arch directory
# (x86_64 for amd64, ARM64 for arm64). Locate it without assuming a fixed arch.
find_namd_binary() {
    local d
    for d in /opt/namd/Linux-*-g++*/; do
        if [ -x "${d}namd3" ]; then
            NAMD_BIN="${d}namd3"
            return 0
        fi
    done
    return 1
}

# NAMD ships the alanine smoke-test inputs (alanin.pdb/.psf/.params) together
# with the alanin config under src/ (see release notes quick test).
find_alanin_inputs() {
    local dir
    for dir in /opt/namd/src /opt/namd; do
        if [ -f "${dir}/alanin.psf" ] && [ -f "${dir}/alanin.pdb" ] && [ -f "${dir}/alanin.params" ]; then
            ALANIN_DIR="${dir}"
            return 0
        fi
    done
    return 1
}

# Minimal dynamics config derived from the NAMD 3.0 User's Guide "Sample
# configuration files" alanine example, with absolute input paths and output
# redirected into the temporary work directory.
write_config() {
    CONFIG="${WORKDIR}/alanin.namd"
    cat > "${CONFIG}" <<EOF
structure       ${ALANIN_DIR}/alanin.psf
coordinates     ${ALANIN_DIR}/alanin.pdb
parameters      ${ALANIN_DIR}/alanin.params

numsteps        100
timestep        1.0
temperature     300K
seed            12345

outputname      ${WORKDIR}/alanin
binaryoutput    no

exclude         scaled1-4
oneFourScaling  1.0
switching       on
switchdist      8.0
cutoff          12.0
pairlistdist    13.5
stepspercycle   20
EOF
}

# Runs the simulation exactly once, waits for it to finish with a bounded
# polling counter (no external `timeout` dependency), and caches the result.
bootstrap() {
    local i
    if [ "${BOOTSTRAPPED}" = "1" ]; then
        return 0
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/namd-test.XXXXXX")" || {
        echo "FATAL: unable to create temporary directory" >&2
        return 1
    }

    if ! find_namd_binary; then
        echo "FATAL: namd3 binary not found under /opt/namd" >&2
        return 1
    fi
    if ! find_alanin_inputs; then
        echo "FATAL: alanine example inputs (alanin.psf/pdb/params) not found" >&2
        return 1
    fi
    if ! write_config; then
        echo "FATAL: unable to write namd3 configuration" >&2
        return 1
    fi

    RUN_LOG="${WORKDIR}/namd3.log"
    "${NAMD_BIN}" "${CONFIG}" >"${RUN_LOG}" 2>&1 &
    NAMD_PID=$!

    i=0
    while kill -0 "${NAMD_PID}" 2>/dev/null; do
        i=$((i + 1))
        if [ "${i}" -gt 120 ]; then
            kill "${NAMD_PID}" 2>/dev/null
            RUN_RC=124
            BOOTSTRAPPED=1
            return 0
        fi
        sleep 1
    done
    wait "${NAMD_PID}"
    RUN_RC=$?
    BOOTSTRAPPED=1
    return 0
}

test_version() {
    local content version

    if [ "${RUN_RC}" != "0" ]; then
        echo "FAIL: namd3 exited with status ${RUN_RC}; no version banner"
        return 1
    fi

    content="$(< "${RUN_LOG}")"
    if [[ "${content}" =~ NAMD[[:space:]]+([0-9][0-9A-Za-z._-]*)[[:space:]]+for[[:space:]] ]]; then
        version="${BASH_REMATCH[1]}"
    else
        echo "FAIL: NAMD version banner not found in namd3 output"
        return 1
    fi

    if [ -z "${version}" ] || [ "${version}" != "${EXPECTED_VERSION}" ]; then
        echo "FAIL: version mismatch: expected='${EXPECTED_VERSION}' actual='${version}'"
        return 1
    fi

    echo "PASS: exact NAMD version ${version}"
    return 0
}

test_core_function() {
    local coor vel

    if [ "${RUN_RC}" != "0" ]; then
        echo "FAIL: namd3 alanine simulation did not complete (exit ${RUN_RC})"
        return 1
    fi

    coor="${WORKDIR}/alanin.coor"
    vel="${WORKDIR}/alanin.vel"
    if [ ! -s "${coor}" ] || [ ! -s "${vel}" ]; then
        echo "FAIL: namd3 did not write final coordinate/velocity output files"
        return 1
    fi

    echo "PASS: alanine MD simulation completed and wrote coordinate/velocity output"
    return 0
}

main() {
    local failures=0

    if ! bootstrap; then
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"