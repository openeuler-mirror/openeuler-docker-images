#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# The Dockerfile installs the compiled gadget binary to /usr/local/bin/gadget
# and the man page to /usr/local/share/man/man1/gadget.1.
GADGET_BIN="/usr/local/bin/gadget"

WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/gadget2-test.XXXXXX")"

cleanup() {
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

# gadget honours GADGET_WORKING_DIR / GADGET_DATA_DIR (documented in gadget.1).
# Point both at a freshly created writable directory so the binary can always
# chdir during startup regardless of how the container was launched.
export GADGET_WORKING_DIR="${WORKDIR}"
export GADGET_DATA_DIR="${WORKDIR}"

test_binary() {
    if [ ! -x "${GADGET_BIN}" ]; then
        printf 'FAIL: %s is not executable\n' "${GADGET_BIN}"
        return 1
    fi
    printf 'PASS: %s binary is executable\n' "${GADGET_BIN}"
}

test_version() {
    local out version_line version

    # gadget --version prints a banner of the form:
    #   Gadget version 2.3.5 running on <hostname> <timestamp>
    # (src/runid.cc RunID::Print, version from the DESCRIPTION Version field).
    out="$("${GADGET_BIN}" --version 2>&1)"
    version_line="${out%%$'\n'*}"
    version="${version_line#Gadget version }"
    version="${version%% running on*}"

    if [ "${version}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact version %s\n' "${version}"
        return 0
    fi

    printf 'FAIL: expected version <%s>, got <%s>\n' "${EXPECTED_VERSION}" "${version}"
    return 1
}

test_help() {
    local out

    out="$("${GADGET_BIN}" -h 2>&1)"
    if printf '%s' "${out}" | grep -q "Options for running Gadget:" \
        && printf '%s' "${out}" | grep -q "perform a single (simulation) model run" \
        && printf '%s' "${out}" | grep -q "display version information and exit"; then
        printf 'PASS: help screen lists documented run options\n'
        return 0
    fi

    printf 'FAIL: help screen missing documented run options\n'
    return 1
}

main() {
    local failures=0

    test_binary  || failures=$((failures + 1))
    test_version || failures=$((failures + 1))
    test_help    || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi

    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
