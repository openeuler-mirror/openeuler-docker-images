#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PRIMER3_CORE="primer3_core"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_binary() {
    if command -v "${PRIMER3_CORE}" >/dev/null 2>&1; then
        printf 'PASS: %s binary available on PATH\n' "${PRIMER3_CORE}"
        return 0
    fi
    printf 'FAIL: %s binary not found on PATH\n' "${PRIMER3_CORE}" >&2
    return 1
}

test_version() {
    local output rc actual

    output="$("${PRIMER3_CORE}" --about 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: %s --about exited %s: %s\n' \
            "${PRIMER3_CORE}" "${rc}" "${output}" >&2
        return 1
    fi

    case "${output}" in
        "libprimer3 release "*)
            actual="${output#libprimer3 release }"
            ;;
        *)
            printf 'FAIL: unexpected version output: <%s>\n' "${output}" >&2
            return 1
            ;;
    esac

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: exact version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_design() {
    local input output rc line

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }
    input="${WORK_DIR}/primer3_input.txt"

    cat > "${input}" <<'EOF'
SEQUENCE_ID=example
SEQUENCE_TEMPLATE=tattggtgaagcctcaggtagtgcagaatatgaaacttcaggatccagtgggcatgctactggtagtgctgccggccttacaggcattatggtggcaaagtcgacagagttta
PRIMER_TASK=generic
PRIMER_PICK_LEFT_PRIMER=1
PRIMER_PICK_INTERNAL_OLIGO=0
PRIMER_PICK_RIGHT_PRIMER=1
PRIMER_OPT_SIZE=20
PRIMER_MIN_SIZE=18
PRIMER_MAX_SIZE=22
PRIMER_PRODUCT_SIZE_RANGE=75-150
PRIMER_EXPLAIN_FLAG=1
=
EOF

    output="$("${PRIMER3_CORE}" "${input}" 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: %s exited %s on Boulder-IO input: %s\n' \
            "${PRIMER3_CORE}" "${rc}" "${output}" >&2
        return 1
    fi

    if printf '%s\n' "${output}" | grep -Fq 'PRIMER_ERROR='; then
        printf 'FAIL: %s reported PRIMER_ERROR: %s\n' \
            "${PRIMER3_CORE}" "${output}" >&2
        return 1
    fi

    for line in \
        'PRIMER_LEFT_0_SEQUENCE=gtgaagcctcaggtagtgca' \
        'PRIMER_RIGHT_0_SEQUENCE=ctctgtcgactttgccacca' \
        'PRIMER_PAIR_0_PRODUCT_SIZE=104'; do
        if ! printf '%s\n' "${output}" | grep -Fxq -- "${line}"; then
            printf 'FAIL: missing expected output line <%s>\n' "${line}" >&2
            printf 'FAIL: actual primer3_core output (truncated):\n%s\n' \
                "${output:0:2000}" >&2
            return 1
        fi
    done

    printf 'PASS: primer3_core designed the expected primer pair (product size 104)\n'
    return 0
}

main() {
    local failures=0

    if ! test_binary; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_design; then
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
