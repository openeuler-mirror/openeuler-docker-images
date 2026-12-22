#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local modcache="${GOMODCACHE:-/go/pkg/mod}"
    local module_dir detected="" count=0

    for module_dir in "${modcache}/github.com/bytedance/sonic@v"*; do
        if [[ -d "${module_dir}" ]]; then
            detected="${module_dir##*/sonic@v}"
            count=$((count + 1))
        fi
    done

    if (( count == 0 )); then
        printf 'FAIL: installed sonic module not found under %s/github.com/bytedance\n' "${modcache}" >&2
        return 1
    fi

    if (( count > 1 )); then
        printf 'FAIL: multiple sonic module versions installed under %s/github.com/bytedance (last seen: %s)\n' \
            "${modcache}" "${detected}" >&2
        return 1
    fi

    if [[ "${detected}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${detected}" >&2
        return 1
    fi

    printf 'PASS: exact installed sonic module version: %s\n' "${detected}"
}

test_core_function() {
    local output rc expected_output

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    fi
    mkdir -p "${WORK_DIR}/app"

    cat > "${WORK_DIR}/app/go.mod" <<EOF
module soniccheck

go 1.18

require github.com/bytedance/sonic v${EXPECTED_VERSION}
EOF

    cat > "${WORK_DIR}/app/main.go" <<'EOF'
package main

import (
	"fmt"
	"os"

	"github.com/bytedance/sonic"
)

type payload struct {
	Name  string `json:"name"`
	Count int    `json:"count"`
}

func main() {
	if sonic.APIKind != sonic.UseSonicJSON {
		fmt.Fprintf(os.Stderr, "sonic implementation inactive: APIKind=%d\n", sonic.APIKind)
		os.Exit(1)
	}
	in := payload{Name: "openEuler", Count: 42}
	encoded, err := sonic.Marshal(in)
	if err != nil {
		fmt.Fprintf(os.Stderr, "marshal failed: %v\n", err)
		os.Exit(1)
	}
	if string(encoded) != `{"name":"openEuler","count":42}` {
		fmt.Fprintf(os.Stderr, "unexpected JSON output: %s\n", encoded)
		os.Exit(1)
	}
	var out payload
	if err := sonic.Unmarshal(encoded, &out); err != nil {
		fmt.Fprintf(os.Stderr, "unmarshal failed: %v\n", err)
		os.Exit(1)
	}
	if out != in {
		fmt.Fprintf(os.Stderr, "round-trip mismatch: got %+v want %+v\n", out, in)
		os.Exit(1)
	}
	if err := sonic.Unmarshal([]byte("{"), &out); err == nil {
		fmt.Fprintln(os.Stderr, "invalid JSON was accepted")
		os.Exit(1)
	}
	fmt.Printf("api_kind=%d json=%s\n", sonic.APIKind, string(encoded))
}
EOF

    export GOCACHE="${WORK_DIR}/gocache"
    export GOTOOLCHAIN=local
    export GOPROXY=off
    export GOSUMDB=off

    if output="$(cd "${WORK_DIR}/app" && GOFLAGS=-mod=mod go build -ldflags="-checklinkname=0" -o "${WORK_DIR}/soniccheck" . 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: building sonic test program exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${WORK_DIR}/soniccheck" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sonic test program exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected_output='api_kind=1 json={"name":"openEuler","count":42}'
    if [[ "${output}" != "${expected_output}" ]]; then
        printf 'FAIL: core result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_output}" "${output}" >&2
        return 1
    fi

    printf 'PASS: sonic marshal/unmarshal round-trip: %s\n' "${output}"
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
