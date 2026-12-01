#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# KunpengTest functional test for reedsolomon.
#
# This image builds four example tools from github.com/klauspost/reedsolomon
# (tag v${VERSION}): simple-encoder, simple-decoder, stream-encoder and
# stream-decoder. None of these binaries exposes a --version flag or embeds any
# package version metadata, so this script only performs real functional
# assertions (encode -> lose a shard -> reconstruct -> decode and compare).
# The image version is verified by the pipeline against the upstream release
# tag; the guard below only enforces that EXPECTED_VERSION is injected.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

resolve_bin() {
    local tool="$1"
    if [ -x "/usr/local/bin/${tool}" ]; then
        printf '%s\n' "/usr/local/bin/${tool}"
        return 0
    fi
    if command -v "${tool}" >/dev/null 2>&1; then
        command -v "${tool}"
        return 0
    fi
    return 1
}

# run_roundtrip exercises the core Reed-Solomon data path:
#   1. write a 4096-byte (divisible by the 4 data shards) source file
#   2. encode into 4 data + 2 parity shards
#   3. drop one data shard to force forward-error-correction
#   4. decode into a separate output file
#   5. verify the decoded bytes are identical to the source
run_roundtrip() {
    local encoder="$1" decoder="$2" dir="$3"
    local src="$dir/source" out="$dir/decoded"
    local rc i count h1 h2

    if ! dd if=/dev/urandom of="$src" bs=4096 count=1 >/dev/null 2>&1; then
        return 1
    fi

    "$encoder" -data 4 -par 2 "$src" >/dev/null 2>&1
    rc=$?
    if [ "$rc" -ne 0 ]; then
        return 1
    fi

    count=0
    for i in 0 1 2 3 4 5; do
        if [ -s "$src.$i" ]; then
            count=$((count + 1))
        fi
    done
    if [ "$count" -ne 6 ]; then
        return 1
    fi

    rm -f "$src.1"

    "$decoder" -data 4 -par 2 -out "$out" "$src" >/dev/null 2>&1
    rc=$?
    if [ "$rc" -ne 0 ]; then
        return 1
    fi

    h1="$(sha256sum "$src" 2>/dev/null)"
    h2="$(sha256sum "$out" 2>/dev/null)"
    h1="${h1%% *}"
    h2="${h2%% *}"
    if [ -z "$h1" ] || [ "$h1" != "$h2" ]; then
        return 1
    fi
    return 0
}

test_simple_encoder_decoder() {
    local enc dec dir
    enc="$(resolve_bin simple-encoder)" || { echo "FAIL: simple-encoder binary not found"; return 1; }
    dec="$(resolve_bin simple-decoder)" || { echo "FAIL: simple-decoder binary not found"; return 1; }

    dir="${WORKDIR}/simple"
    mkdir -p "$dir" || { echo "FAIL: cannot create simple test dir"; return 1; }

    if run_roundtrip "$enc" "$dec" "$dir"; then
        echo "PASS: simple-encoder/simple-decoder encode, reconstruct a lost shard and round-trip data"
        return 0
    fi
    echo "FAIL: simple-encoder/simple-decoder round-trip with shard reconstruction"
    return 1
}

test_stream_encoder_decoder() {
    local enc dec dir
    enc="$(resolve_bin stream-encoder)" || { echo "FAIL: stream-encoder binary not found"; return 1; }
    dec="$(resolve_bin stream-decoder)" || { echo "FAIL: stream-decoder binary not found"; return 1; }

    dir="${WORKDIR}/stream"
    mkdir -p "$dir" || { echo "FAIL: cannot create stream test dir"; return 1; }

    if run_roundtrip "$enc" "$dec" "$dir"; then
        echo "PASS: stream-encoder/stream-decoder encode, reconstruct a lost shard and round-trip data"
        return 0
    fi
    echo "FAIL: stream-encoder/stream-decoder round-trip with shard reconstruction"
    return 1
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d)"
    if [ ! -d "${WORKDIR}" ]; then
        echo "FATAL: cannot create temporary working directory"
        return 1
    fi

    test_simple_encoder_decoder || failures=$((failures + 1))
    test_stream_encoder_decoder  || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
