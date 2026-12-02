#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Kubeflow's notebook-controller and profile-controller are built from the
# upstream tag v${VERSION} and expose neither a --version flag nor package
# metadata, so no semantic version assertion is possible inside the image. The
# exact image version is verified by the pipeline against the upstream kubeflow
# tag / commit / artifact evidence. This script only performs functional
# assertions against the two controller binaries shipped in the image.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

NOTEBOOK_BIN="/usr/local/bin/notebook-controller"
PROFILE_BIN="/usr/local/bin/profile-controller"

test_notebook_controller() {
    local out
    if [ ! -x "${NOTEBOOK_BIN}" ]; then
        printf 'FAIL: notebook-controller not executable at %s\n' "${NOTEBOOK_BIN}"
        return 1
    fi
    out="$("${NOTEBOOK_BIN}" --help 2>&1 || true)"
    case "${out}" in
        *-metrics-addr*) ;;
        *)
            printf 'FAIL: notebook-controller --help did not expose the expected -metrics-addr flag\n'
            return 1
            ;;
    esac
    printf 'PASS: notebook-controller runs and exposes its expected CLI flags\n'
}

test_profile_controller() {
    local out
    if [ ! -x "${PROFILE_BIN}" ]; then
        printf 'FAIL: profile-controller not executable at %s\n' "${PROFILE_BIN}"
        return 1
    fi
    out="$("${PROFILE_BIN}" --help 2>&1 || true)"
    case "${out}" in
        *-metrics-bind-address*) ;;
        *)
            printf 'FAIL: profile-controller --help did not expose the expected -metrics-bind-address flag\n'
            return 1
            ;;
    esac
    printf 'PASS: profile-controller runs and exposes its expected CLI flags\n'
}

main() {
    local failures=0
    test_notebook_controller || failures=$((failures + 1))
    test_profile_controller || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"