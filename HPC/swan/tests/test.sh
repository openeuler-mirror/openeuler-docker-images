#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Fallback script: AI generation was unavailable or did not pass the static
# contract. It only checks image integrity; replace it with application
# specific functional cases.

EXPECTED_VERSION="${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_os_identity() {
    local release id
    release="/etc/os-release"
    if [ ! -r "${release}" ]; then
        echo "FAIL: ${release} is missing"
        return 1
    fi
    id="$(. "${release}"; printf '%s' "${ID:-}")"
    if [ "${id,,}" = "openeuler" ]; then
        echo "PASS: image reports ID=openeuler"
        return 0
    fi
    echo "FAIL: unexpected image ID '${id}'"
    return 1
}

test_package_database() {
    local count
    if ! command -v rpm >/dev/null 2>&1; then
        echo "FAIL: rpm is not available in the image"
        return 1
    fi
    count="$(rpm -qa 2>/dev/null | wc -l)"
    if [ "${count}" -gt 0 ]; then
        echo "PASS: rpm database lists ${count} packages"
        return 0
    fi
    echo "FAIL: rpm database is empty"
    return 1
}

main() {
    local failures=0
    test_os_identity      || failures=$((failures + 1))
    test_package_database || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
