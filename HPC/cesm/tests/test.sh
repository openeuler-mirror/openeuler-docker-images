#!/bin/bash
# CESM ships no compiled `--version` binary. The upstream `describe_version`
# tool (top level of the CESM checkout) reports the source version from the
# repository tags, e.g. "release-cesm2.1.5-0-g7a6c5b0". The semantic version is
# the `release-cesm<X>` tag component; it is compared exactly with
# EXPECTED_VERSION below.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

CESMROOT="${CESMROOT:-/opt/ncar/cesm2}"
CIME_SCRIPTS="${CESMROOT}/cime/scripts"

WORKDIR=""
CASE_DIR=""

# The harness runs a non-login bash, so source the image's CESM profile to get
# CIME_MACHINE and the CIME script path even though the script also uses
# absolute paths.
if [ -r /etc/profile.d/escomp.sh ]; then
    . /etc/profile.d/escomp.sh >/dev/null 2>&1 || true
fi
export CESMROOT
export CIME_MACHINE="${CIME_MACHINE:-container}"
export PATH="${PATH}:/usr/local/bin"

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Run an application command in the background and bound it by a poll counter
# (the image has no guaranteed `timeout` binary). Returns the command's exit
# status, or 124 if the poll limit was reached.
run_limited() {
    local dir="$1" limit="$2" log="$3"
    shift 3

    ( cd "${dir}" && "$@" ) >"${log}" 2>&1 &
    local pid=$!
    local count=0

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
}

test_version() {
    local log="${WORKDIR}/version.log" rc desc ver

    if [ ! -f "${CESMROOT}/describe_version" ]; then
        echo "FAIL: CESM describe_version not found under ${CESMROOT}"
        return 1
    fi

    run_limited "${CESMROOT}" 180 "${log}" ./describe_version
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: describe_version exited ${rc}"
        return 1
    fi

    desc="$(grep -m1 -E '^release-cesm[0-9]' "${log}" || true)"
    if [ -z "${desc}" ]; then
        echo "FAIL: describe_version output has no release-cesm tag"
        return 1
    fi

    # release-cesm2.1.5-0-g7a6c5b0 -> 2.1.5
    ver="${desc#release-cesm}"
    ver="${ver%%-*}"

    if [ "${ver}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: CESM version ${ver} matches expected (git describe ${desc})"
        return 0
    fi
    echo "FAIL: version mismatch: expected=<${EXPECTED_VERSION}> actual=<${ver}> (git describe ${desc})"
    return 1
}

test_query_config() {
    local log="${WORKDIR}/query_config.log" rc

    if [ ! -f "${CIME_SCRIPTS}/query_config" ]; then
        echo "FAIL: CIME query_config not found under ${CIME_SCRIPTS}"
        return 1
    fi

    run_limited "${CESMROOT}" 120 "${log}" "${CIME_SCRIPTS}/query_config" --compsets all
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: query_config --compsets all exited ${rc}"
        return 1
    fi

    if grep -qE '^[[:space:]]*F2000climo[[:space:]]*:' "${log}"; then
        echo "PASS: CIME recognizes the F2000climo compset"
        return 0
    fi
    echo "FAIL: F2000climo not listed by query_config --compsets all"
    return 1
}

test_create_case() {
    local log="${WORKDIR}/create_newcase.log" rc env_case env_build
    local caseval compset grid errline

    CASE_DIR="${WORKDIR}/mycase"

    run_limited "${WORKDIR}" 300 "${log}" \
        "${CIME_SCRIPTS}/create_newcase" \
        --case "${CASE_DIR}" --compset F2000climo --res f19_g17 --run-unsupported
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        errline="$(grep -iE 'error|fail' "${log}" | tail -n 1 || true)"
        echo "FAIL: create_newcase exited ${rc}: ${errline}"
        return 1
    fi

    env_case="${CASE_DIR}/env_case.xml"
    env_build="${CASE_DIR}/env_build.xml"
    if [ ! -f "${env_case}" ] || [ ! -f "${env_build}" ]; then
        echo "FAIL: create_newcase did not produce the case XML files"
        return 1
    fi

    caseval="$(sed -n 's/.*<entry id="CASE" value="\([^"]*\)".*/\1/p' "${env_case}" | head -n 1)"
    compset="$(sed -n 's/.*<entry id="COMPSET" value="\([^"]*\)".*/\1/p' "${env_case}" | head -n 1)"
    grid="$(sed -n 's/.*<entry id="GRID" value="\([^"]*\)".*/\1/p' "${env_build}" | head -n 1)"

    if [ "${caseval}" != "mycase" ]; then
        echo "FAIL: created case name is '${caseval}', expected 'mycase'"
        return 1
    fi

    case "${compset}" in
        2000_CAM60*) ;;
        *)
            echo "FAIL: created case COMPSET '${compset}' is not F2000climo"
            return 1
            ;;
    esac

    case "${grid}" in
        a%1.9x2.5*) ;;
        *)
            echo "FAIL: created case GRID '${grid}' is not f19_g17"
            return 1
            ;;
    esac

    echo "PASS: create_newcase built F2000climo/f19_g17 case (COMPSET=${compset})"
    return 0
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/cesm-test.XXXXXX")" || {
        echo "FATAL: unable to create a temporary directory"
        return 1
    }

    test_version || failures=$((failures + 1))
    test_query_config || failures=$((failures + 1))
    test_create_case || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
