#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# code_saturne is installed with --prefix=/usr/local. The launcher is
# /usr/local/bin/code_saturne (on PATH); the backend solver binary lives in
# pkglibexecdir (/usr/local/libexec/code_saturne/cs_solver) and is the only
# binary with an exact semantic-version output: `cs_solver --version` prints
# "<app name> version <PACKAGE_VERSION>" where PACKAGE_VERSION is the tagged
# release version (no git revision suffix, unlike `code_saturne info --version`).
CS_SOLVER="/usr/local/libexec/code_saturne/cs_solver"

WORKDIR=""
cleanup() {
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

test_version() {
    local out ver

    if [ ! -x "${CS_SOLVER}" ]; then
        echo "FAIL: solver binary not found: ${CS_SOLVER}"
        return 1
    fi

    out="$("${CS_SOLVER}" --version 2>/dev/null || true)"

    case "${out}" in
        *" version "*)
            ver="${out##*version }"
            ;;
        *)
            echo "FAIL: unexpected solver version output: ${out}"
            return 1
            ;;
    esac

    if [ "${ver}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: exact solver version ${EXPECTED_VERSION}"
        return 0
    fi

    echo "FAIL: expected version ${EXPECTED_VERSION}, got ${ver}"
    return 1
}

test_create_study() {
    local study out p

    if ! command -v code_saturne >/dev/null 2>&1; then
        echo "FAIL: code_saturne launcher not found in PATH"
        return 1
    fi

    study="${WORKDIR}/study"

    if ! out="$(cd "${WORKDIR}" && code_saturne create -s study -c CASE1 2>&1)"; then
        echo "FAIL: code_saturne create failed: ${out}"
        return 1
    fi

    for p in \
        "${study}/MESH" \
        "${study}/POST" \
        "${study}/CASE1/DATA/setup.xml" \
        "${study}/CASE1/DATA/run.cfg" \
        "${study}/CASE1/SRC" \
        "${study}/CASE1/RESU"; do
        if [ ! -e "${p}" ]; then
            echo "FAIL: study creation missing ${p}"
            return 1
        fi
    done

    if [ ! -s "${study}/CASE1/DATA/setup.xml" ]; then
        echo "FAIL: created setup.xml is empty"
        return 1
    fi

    echo "PASS: study/case tree created (MESH, POST, DATA/setup.xml, run.cfg, SRC, RESU)"
    return 0
}

test_solver_system_info() {
    local out

    if [ ! -x "${CS_SOLVER}" ]; then
        echo "FAIL: solver binary not found: ${CS_SOLVER}"
        return 1
    fi

    out="$("${CS_SOLVER}" --system-info 2>&1 || true)"

    if ! printf '%s\n' "${out}" | grep -q "MPI version:"; then
        echo "FAIL: system info does not report the MPI version"
        return 1
    fi

    if ! printf '%s\n' "${out}" | grep -q "Open MPI"; then
        echo "FAIL: system info does not report the Open MPI library"
        return 1
    fi

    echo "PASS: solver backend reports Open MPI build/system info"
    return 0
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/cs-test.XXXXXX")"

    test_version          || failures=$((failures + 1))
    test_create_study     || failures=$((failures + 1))
    test_solver_system_info || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"