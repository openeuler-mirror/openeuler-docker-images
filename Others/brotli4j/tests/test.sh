#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BROTLI4J_HOME="${BROTLI4J_HOME:-/opt/brotli4j}"
LIB_DIR="${BROTLI4J_HOME}/lib"
DEMO_DIR="${BROTLI4J_HOME}/demo"
DEMO_CLASS="demo.Brotli4jDemo"
EXPECTED_ORIGINAL_SIZE=64
EXPECTED_TEXT="Brotli4j provides Brotli compression and decompression for Java."

TMP_CHECK_DIR=""

cleanup() {
    if [[ -n "${TMP_CHECK_DIR}" && -d "${TMP_CHECK_DIR}" ]]; then
        rm -rf "${TMP_CHECK_DIR}"
    fi
}

trap cleanup EXIT

test_version() {
    local jar_file="${LIB_DIR}/brotli4j-${EXPECTED_VERSION}.jar"
    local props actual

    if [[ ! -f "${jar_file}" ]]; then
        printf 'FAIL: versioned jar not found: %s\n' "${jar_file}" >&2
        return 1
    fi

    if ! command -v jar >/dev/null 2>&1; then
        printf 'FAIL: jar tool not found in PATH\n' >&2
        return 1
    fi

    TMP_CHECK_DIR="$(mktemp -d)"
    if ! (cd "${TMP_CHECK_DIR}" && jar xf "${jar_file}" META-INF/maven/com.aayushatharva.brotli4j/brotli4j/pom.properties); then
        printf 'FAIL: unable to extract Maven metadata from %s\n' "${jar_file}" >&2
        return 1
    fi

    props="${TMP_CHECK_DIR}/META-INF/maven/com.aayushatharva.brotli4j/brotli4j/pom.properties"
    if [[ ! -f "${props}" ]]; then
        printf 'FAIL: Maven metadata missing from %s\n' "${jar_file}" >&2
        return 1
    fi

    actual="$(sed -n 's/^version=//p' "${props}")"
    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact brotli4j version: %s\n' "${actual}"
}

test_compress_decompress_demo() {
    local output rc line size_value
    local original_ok=0 compressed_ok=0 decompressed_ok=0

    if output="$(java -cp "${LIB_DIR}/*:${DEMO_DIR}" "${DEMO_CLASS}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s exited %s: %s\n' "${DEMO_CLASS}" "${rc}" "${output}" >&2
        return 1
    fi

    while IFS= read -r line; do
        case "${line}" in
            "Original size: ${EXPECTED_ORIGINAL_SIZE}")
                original_ok=1
                ;;
            "Decompressed: ${EXPECTED_TEXT}")
                decompressed_ok=1
                ;;
            "Compressed size: "*)
                size_value="${line#Compressed size: }"
                if [[ "${size_value}" =~ ^[0-9]+$ ]] && (( size_value > 0 )); then
                    compressed_ok=1
                fi
                ;;
        esac
    done <<< "${output}"

    if (( original_ok != 1 )); then
        printf 'FAIL: missing exact original-size line in output: %s\n' "${output}" >&2
        return 1
    fi
    if (( compressed_ok != 1 )); then
        printf 'FAIL: missing valid compressed-size line in output: %s\n' "${output}" >&2
        return 1
    fi
    if (( decompressed_ok != 1 )); then
        printf 'FAIL: decompressed text mismatch in output: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: Brotli compression and decompression roundtrip\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_compress_decompress_demo; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
