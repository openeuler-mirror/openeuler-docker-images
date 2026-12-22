#!/bin/bash
set -o pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="msgp"
VERSION_FILE="/usr/local/share/msgp/VERSION"
WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local output rc version

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        fail "binary not found in PATH: ${BINARY}"
        return 1
    fi

    if [[ ! -f "${VERSION_FILE}" ]]; then
        fail "version file not found: ${VERSION_FILE}"
        return 1
    fi

    if version="$(cat "${VERSION_FILE}" 2>&1)"; then
        :
    else
        rc=$?
        fail "could not read version file (${rc}): ${version}"
        return 1
    fi

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${version}>"
        return 1
    fi

    if output="$(go version -m "$(command -v "${BINARY}")" 2>&1)"; then
        :
    else
        rc=$?
        fail "go version -m exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != *"path	github.com/tinylib/msgp"* ]]; then
        fail "binary module path mismatch: ${output}"
        return 1
    fi

    if [[ "${output}" != *"vcs.modified=false"* ]]; then
        fail "binary was not built from a clean VCS checkout: ${output}"
        return 1
    fi

    printf 'PASS: exact version %s\n' "${version}"
}

test_core_function() {
    local output rc

    WORKDIR="$(mktemp -d /tmp/msgp-test.XXXXXX)" || {
        fail "cannot create temporary working directory"
        return 1
    }

    cat > "${WORKDIR}/go.mod" <<'EOF'
module example.com/msgptest

go 1.24
EOF

    cat > "${WORKDIR}/sample.go" <<'EOF'
package sample

type Person struct {
	Name string `msg:"name"`
	Age  int    `msg:"age"`
}
EOF

    if output="$(cd "${WORKDIR}" && "${BINARY}" -file sample.go 2>&1)"; then
        :
    else
        rc=$?
        fail "msgp exited ${rc}: ${output}"
        return 1
    fi

    if [[ ! -s "${WORKDIR}/sample_gen.go" ]]; then
        fail "generated file sample_gen.go was not created"
        return 1
    fi

    if [[ ! -s "${WORKDIR}/sample_gen_test.go" ]]; then
        fail "generated test file sample_gen_test.go was not created"
        return 1
    fi

    if ! grep -Eq 'func \(z (\*)?Person\) MarshalMsg\(' "${WORKDIR}/sample_gen.go"; then
        fail "generated file is missing MarshalMsg method"
        return 1
    fi

    if ! grep -Eq 'func \(z (\*)?Person\) UnmarshalMsg\(' "${WORKDIR}/sample_gen.go"; then
        fail "generated file is missing UnmarshalMsg method"
        return 1
    fi

    if ! grep -Eq 'func \(z (\*)?Person\) EncodeMsg\(' "${WORKDIR}/sample_gen.go"; then
        fail "generated file is missing EncodeMsg method"
        return 1
    fi

    if ! grep -Eq 'func \(z (\*)?Person\) DecodeMsg\(' "${WORKDIR}/sample_gen.go"; then
        fail "generated file is missing DecodeMsg method"
        return 1
    fi

    printf 'PASS: generated MessagePack serialization methods for Go struct\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
