#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="gozstd"
SOURCE_DIR="/usr/local/src/gozstd"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

write_program() {
    cat > "${WORK_DIR}/go.mod" <<EOF
module example.com/gozstdtest

go 1.12

require github.com/valyala/gozstd v${EXPECTED_VERSION}

replace github.com/valyala/gozstd => ${SOURCE_DIR}
EOF

    cat > "${WORK_DIR}/main.go" <<'EOF'
package main

import (
	"bytes"
	"fmt"
	"os"

	"github.com/valyala/gozstd"
)

func failf(format string, args ...interface{}) {
	fmt.Fprintf(os.Stderr, format+"\n", args...)
	os.Exit(1)
}

func makePayload() []byte {
	unit := []byte("gozstd real compression payload 0123456789 abcdefghijklmnopqrstuvwxyz\n")
	data := make([]byte, 0, len(unit)*1024)
	for i := 0; i < 1024; i++ {
		data = append(data, unit...)
	}
	return data
}

func blockRoundtrip() {
	data := makePayload()
	compressed := gozstd.Compress(nil, data)
	if len(compressed) < 4 {
		failf("compressed output too short: %d", len(compressed))
	}
	if compressed[0] != 0x28 || compressed[1] != 0xb5 || compressed[2] != 0x2f || compressed[3] != 0xfd {
		failf("unexpected zstd frame magic: % x", compressed[:4])
	}
	if len(compressed) >= len(data) {
		failf("compressed data not smaller: compressed=%d original=%d", len(compressed), len(data))
	}
	decompressed, err := gozstd.Decompress(nil, compressed)
	if err != nil {
		failf("decompress failed: %v", err)
	}
	if !bytes.Equal(decompressed, data) {
		failf("block roundtrip mismatch: got %d bytes want %d bytes", len(decompressed), len(data))
	}
	if _, err := gozstd.Decompress(nil, []byte("not a zstd frame")); err == nil {
		failf("decompress accepted invalid input")
	}
	fmt.Println("block ok")
}

func streamRoundtrip() {
	data := makePayload()
	var compressed bytes.Buffer
	if err := gozstd.StreamCompress(&compressed, bytes.NewReader(data)); err != nil {
		failf("stream compress failed: %v", err)
	}
	if compressed.Len() < 4 {
		failf("stream compressed output too short: %d", compressed.Len())
	}
	magic := compressed.Bytes()[:4]
	if magic[0] != 0x28 || magic[1] != 0xb5 || magic[2] != 0x2f || magic[3] != 0xfd {
		failf("unexpected stream zstd frame magic: % x", magic)
	}
	var out bytes.Buffer
	if err := gozstd.StreamDecompress(&out, bytes.NewReader(compressed.Bytes())); err != nil {
		failf("stream decompress failed: %v", err)
	}
	if !bytes.Equal(out.Bytes(), data) {
		failf("stream roundtrip mismatch: got %d bytes want %d bytes", out.Len(), len(data))
	}
	fmt.Println("stream ok")
}

func main() {
	if len(os.Args) != 2 {
		failf("usage: gozstdtest block|stream")
	}
	switch os.Args[1] {
	case "block":
		blockRoundtrip()
	case "stream":
		streamRoundtrip()
	default:
		failf("unknown mode: %s", os.Args[1])
	}
}
EOF
}

prepare_workdir() {
    if [[ ! -d "${SOURCE_DIR}" ]]; then
        fail "source directory not found: ${SOURCE_DIR}"
        return 1
    fi

    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d /tmp/gozstd-test.XXXXXX)" || {
            fail "cannot create temporary working directory"
            return 1
        }
        write_program
    fi
}

test_block_roundtrip() {
    local output
    if ! prepare_workdir; then
        return 1
    fi

    if output="$(cd "${WORK_DIR}" && GOPROXY=off CGO_ENABLED=1 go run . block 2>&1)"; then
        if [[ "${output}" == "block ok" ]]; then
            printf 'PASS: %s block roundtrip: %s\n' "${APP_NAME}" "${output}"
            return 0
        fi
        fail "unexpected block output: <${output}>"
        return 1
    fi

    fail "go run block failed: ${output}"
    return 1
}

test_stream_roundtrip() {
    local output
    if ! prepare_workdir; then
        return 1
    fi

    if output="$(cd "${WORK_DIR}" && GOPROXY=off CGO_ENABLED=1 go run . stream 2>&1)"; then
        if [[ "${output}" == "stream ok" ]]; then
            printf 'PASS: %s stream roundtrip: %s\n' "${APP_NAME}" "${output}"
            return 0
        fi
        fail "unexpected stream output: <${output}>"
        return 1
    fi

    fail "go run stream failed: ${output}"
    return 1
}

main() {
    local failures=0

    if ! test_block_roundtrip; then
        failures=$((failures + 1))
    fi
    if ! test_stream_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
