#!/bin/bash
# KunpengTest functional test for nagios (exact version + config pre-flight).
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# The Nagios binary is installed by the Dockerfile at /usr/local/nagios/bin/nagios
# and the source tree (with a self-contained sample config) lives at /opt/nagios.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

NAGIOS_BIN="/usr/local/nagios/bin/nagios"
NAGIOS_CFG="/opt/nagios/t/etc/nagios.cfg"

test_version() {
    local out line reported=""

    out="$("${NAGIOS_BIN}" --version 2>&1 || true)"
    while IFS= read -r line; do
        if [[ "${line}" =~ ^Nagios\ Core\ ([0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
            reported="${BASH_REMATCH[1]}"
            break
        fi
    done <<< "${out}"

    if [[ -z "${reported}" ]]; then
        printf 'FAIL: nagios --version produced no parseable Core version\n'
        return 1
    fi
    if [[ "${reported}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected %s, got %s\n' "${EXPECTED_VERSION}" "${reported}"
        return 1
    fi
    printf 'PASS: Nagios Core version %s\n' "${reported}"
}

test_config_verify() {
    local out rc

    out="$("${NAGIOS_BIN}" -v "${NAGIOS_CFG}" 2>&1)"
    rc=$?

    if [[ ${rc} -ne 0 ]]; then
        printf 'FAIL: nagios -v exited %d: %s\n' "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    if [[ "${out}" != *"Things look okay - No serious problems were detected during the pre-flight check"* ]]; then
        printf 'FAIL: config verification missing success marker: %s\n' "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    printf 'PASS: config pre-flight verification succeeded\n'
}

main() {
    local failures=0

    test_version || failures=$((failures + 1))
    test_config_verify || failures=$((failures + 1))

    if [[ ${failures} -eq 0 ]]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
