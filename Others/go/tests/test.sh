#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out reported src

    if ! command -v go >/dev/null 2>&1; then
        echo "FAIL: go binary not found in PATH"
        return 1
    fi

    out="$(go version 2>&1)"
    reported="${out#go version go}"
    reported="${reported%% *}"

    if [ -z "${reported}" ]; then
        echo "FAIL: could not parse go version from output: ${out}"
        return 1
    fi

    if [ -n "${JSONITER_VERSION:-}" ] && [ "${JSONITER_VERSION#v}" != "${EXPECTED_VERSION}" ]; then
        echo "FAIL: expected JSONITER_VERSION v${EXPECTED_VERSION}, got ${JSONITER_VERSION}"
        return 1
    fi

    src="${GOPATH:-/go}/src/github.com/json-iterator/go"
    if [ ! -f "${src}/go.mod" ] || ! grep -q '^module github.com/json-iterator/go' "${src}/go.mod"; then
        echo "FAIL: json-iterator/go source not found at ${src}"
        return 1
    fi

    echo "PASS: go toolchain ${reported}, json-iterator/go ${JSONITER_VERSION:-v${EXPECTED_VERSION}} source present"
    return 0
}

test_core_function() {
    local dir out build_out

    dir="$(mktemp -d "${TMPDIR:-/tmp}/go-test.XXXXXX")" || {
        echo "FAIL: could not create temporary directory"
        return 1
    }
    WORKDIR="${dir}"

    printf '%s\n' \
        'package main' \
        '' \
        'import "fmt"' \
        '' \
        'func main() {' \
        '    fmt.Println("Hello from Go")' \
        '}' > "${dir}/main.go" || {
        echo "FAIL: could not write main.go"
        return 1
    }

    if ! build_out="$(cd "${dir}" && GOCACHE="${dir}/gocache" go mod init example.com/hello 2>&1)"; then
        echo "FAIL: go mod init failed: ${build_out}"
        return 1
    fi

    if ! build_out="$(cd "${dir}" && GOCACHE="${dir}/gocache" go build -o hello . 2>&1)"; then
        echo "FAIL: go build failed: ${build_out}"
        return 1
    fi

    out="$("${dir}/hello" 2>&1)"
    if [ "${out}" = "Hello from Go" ]; then
        echo "PASS: compile and run Go program: ${out}"
        return 0
    fi

    echo "FAIL: unexpected program output: ${out}"
    return 1
}

test_jsoniter_library() {
    local src smoke out build_out

    src="${GOPATH:-/go}/src/github.com/json-iterator/go"
    if [ ! -d "${src}" ]; then
        echo "FAIL: json-iterator/go source directory not found at ${src}"
        return 1
    fi

    smoke="$(mktemp -d "${src}/autopilot-smoke.XXXXXX")" || {
        echo "FAIL: could not create temporary directory under ${src}"
        return 1
    }

    cat > "${smoke}/main.go" <<'EOF'
package main

import (
    "fmt"

    jsoniter "github.com/json-iterator/go"
)

type payload struct {
    Name string `json:"name"`
    N    int    `json:"n"`
}

func main() {
    var v payload
    if err := jsoniter.Unmarshal([]byte(`{"name":"jsoniter","n":42}`), &v); err != nil {
        panic(err)
    }
    b, err := jsoniter.Marshal(v)
    if err != nil {
        panic(err)
    }
    fmt.Printf("%s:%d:%s\n", v.Name, v.N, b)
}
EOF

    if ! build_out="$(cd "${src}" && GOFLAGS=-mod=mod GOCACHE="${smoke}/gocache" go run "./$(basename "${smoke}")" 2>&1)"; then
        rm -rf "${smoke}"
        echo "FAIL: jsoniter smoke build/run failed: ${build_out}"
        return 1
    fi
    rm -rf "${smoke}"

    out="jsoniter:42:{\"name\":\"jsoniter\",\"n\":42}"
    if [ "${build_out}" = "${out}" ]; then
        echo "PASS: jsoniter library marshal/unmarshal: ${build_out}"
        return 0
    fi

    echo "FAIL: unexpected jsoniter output: ${build_out}"
    return 1
}

main() {
    local failures=0

    test_version         || failures=$((failures + 1))
    test_core_function   || failures=$((failures + 1))
    test_jsoniter_library || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
