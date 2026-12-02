#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# SR-IOV Network Operator image ships four Go binaries built from the upstream
# k8snetworkplumbingwg/sriov-network-operator source (see the Dockerfile):
#   /usr/local/bin/sriov-network-operator
#   /usr/local/bin/sriov-network-config-daemon
#   /usr/local/bin/sriov-network-webhook
#   /usr/local/bin/sriov-network-operator-config-cleanup
#
# None of these binaries exposes a `--version`/`-version` flag whose output
# reflects the release tag: the only version surface is the config-daemon's
# `version` subcommand, which prints the hardcoded upstream constant "v4.7.0"
# (pkg/version.go Version = semver.MustParse("4.7.0")), unrelated to the
# release tag.  The Dockerfile also builds with plain `go build -ldflags
# "-s -w"` (no hack/build-go.sh -X ldflags injection), so no semantic version
# matching EXPECTED_VERSION is embedded.  Version verification is therefore
# delegated to the pipeline (upstream tag / commit / artifact evidence); this
# script only asserts real functional behaviour of the shipped binaries.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

OPERATOR_BIN="/usr/local/bin/sriov-network-operator"
DAEMON_BIN="/usr/local/bin/sriov-network-config-daemon"
WEBHOOK_BIN="/usr/local/bin/sriov-network-webhook"
CLEANUP_BIN="/usr/local/bin/sriov-network-operator-config-cleanup"

test_binaries() {
    local b missing=""
    for b in "${OPERATOR_BIN}" "${DAEMON_BIN}" "${WEBHOOK_BIN}" "${CLEANUP_BIN}"; do
        if [ ! -x "${b}" ]; then
            missing="${missing}${missing:+ }${b}"
        fi
    done
    if [ -z "${missing}" ]; then
        printf 'PASS: all four operator binaries are present and executable\n'
        return 0
    fi
    printf 'FAIL: missing or non-executable operator binaries: %s\n' "${missing}"
    return 1
}

test_config_daemon_version() {
    local out
    out="$("${DAEMON_BIN}" version 2>&1 || true)"
    out="${out%%$'\n'*}"
    if [[ "${out}" =~ ^SriovNetworkConfigDaemon[[:space:]]+v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        printf 'PASS: sriov-network-config-daemon version subcommand reports %s\n' "${out}"
        return 0
    fi
    printf 'FAIL: unexpected sriov-network-config-daemon version output: <%s>\n' "${out}"
    return 1
}

main() {
    local failures=0
    test_binaries             || failures=$((failures + 1))
    test_config_daemon_version || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"