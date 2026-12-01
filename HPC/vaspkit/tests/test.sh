#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# VASPKIT is an interactive Fortran program (no daemon). The Dockerfile only
# installs the compiled `vaspkit` binary at /usr/local/bin/vaspkit; its sole
# interface is a read-eval-print loop driven from stdin. The startup banner's
# title line reports the version, e.g. "VASPKIT Version: 0.52", and task 0
# ("0) Quit") terminates the program. Version evidence therefore comes from
# the software's own banner output rather than package metadata (the binary is
# copied verbatim from the build stage, so there is no rpm/dpkg record).
VASPKIT_BIN="vaspkit"

WORKDIR="$(mktemp -d)"
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Run the interactive program once, feeding the quit command so it exits on
# its own; stdout+stderr are captured (VASPKIT prints to standard output).
run_quit() {
    (cd "${WORKDIR}" && printf '0\n') | "${VASPKIT_BIN}" 2>&1
}

test_binary() {
    if ! command -v "${VASPKIT_BIN}" >/dev/null 2>&1; then
        echo "FAIL: ${VASPKIT_BIN} not found on PATH"
        return 1
    fi
    echo "PASS: ${VASPKIT_BIN} binary available on PATH"
}

test_version() {
    local out version

    out="$(run_quit)"
    # First line mentioning VASPKIT is the banner title carrying the version.
    version="$(printf '%s\n' "${out}" | grep -i -m1 'vaspkit' \
        | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n 1)"

    if [ -z "${version}" ]; then
        echo "FAIL: could not extract a version from ${VASPKIT_BIN} banner"
        return 1
    fi

    if [ "${version}" != "${EXPECTED_VERSION}" ]; then
        echo "FAIL: version mismatch: expected=<${EXPECTED_VERSION}> actual=<${version}>"
        return 1
    fi

    echo "PASS: exact version ${version}"
}

test_menu() {
    local out rc

    out="$(run_quit)"
    rc=$?

    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: ${VASPKIT_BIN} did not exit cleanly after quit (exit ${rc})"
        return 1
    fi

    if ! printf '%s\n' "${out}" | grep -qi 'vaspkit'; then
        echo "FAIL: ${VASPKIT_BIN} startup banner not printed"
        return 1
    fi

    if ! printf '%s\n' "${out}" | grep -qi 'quit'; then
        echo "FAIL: interactive menu quit entry not displayed"
        return 1
    fi

    echo "PASS: interactive menu loaded and quit via task 0"
}

main() {
    local failures=0

    if ! test_binary; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_menu; then
        failures=$((failures + 1))
    fi

    if [ "${failures}" -gt 0 ]; then
        echo "TESTS_FAILED: ${failures} failure(s)"
        return 1
    fi

    echo "ALL_TESTS_PASSED"
}

main "$@"
