#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="samblaster"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

create_sam() {
    local sam="$1"

    printf '%s\n' \
        $'@HD\tVN:1.6\tSO:queryname' \
        $'@SQ\tSN:chr1\tLN:1000' \
        $'pair1\t99\tchr1\t100\t60\t20M\t=\t200\t120\tACGTACGTACGTACGTACGT\tIIIIIIIIIIIIIIIIIIII' \
        $'pair1\t147\tchr1\t200\t60\t20M\t=\t100\t-120\tTTTTGGGGCCAACCGGTTAA\tIIIIIIIIIIIIIIIIIIII' \
        $'pair2\t99\tchr1\t100\t60\t20M\t=\t200\t120\tACGTACGTACGTACGTACGT\tIIIIIIIIIIIIIIIIIIII' \
        $'pair2\t147\tchr1\t200\t60\t20M\t=\t100\t-120\tTTTTGGGGCCAACCGGTTAA\tIIIIIIIIIIIIIIIIIIII' \
        > "${sam}"
}

test_version() {
    local output rc actual

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "samblaster: Version "* ]]; then
        printf 'FAIL: unexpected version output: <%s>\n' "${output}" >&2
        return 1
    fi

    actual="${output#samblaster: Version }"
    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_mark_duplicates() {
    local input="${WORK_DIR}/input.sam"
    local output="${WORK_DIR}/marked.sam"
    local log="${WORK_DIR}/mark.log"
    local rc qname flag rest total=0
    local p1_first=0 p1_second=0 p2_first=0 p2_second=0

    create_sam "${input}"

    if "${BINARY}" -i "${input}" -o "${output}" > "${log}" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: samblaster duplicate marking exited %s:\n' "${rc}" >&2
        cat "${log}" >&2
        return 1
    fi

    if [[ ! -s "${output}" ]]; then
        printf 'FAIL: samblaster produced no output SAM: %s\n' "${output}" >&2
        cat "${log}" >&2
        return 1
    fi

    while IFS=$'\t' read -r qname flag rest; do
        case "${qname}:${flag}" in
            @*:*) ;;
            pair1:99)
                p1_first=$((p1_first + 1))
                total=$((total + 1))
                ;;
            pair1:147)
                p1_second=$((p1_second + 1))
                total=$((total + 1))
                ;;
            pair2:1123)
                p2_first=$((p2_first + 1))
                total=$((total + 1))
                ;;
            pair2:1171)
                p2_second=$((p2_second + 1))
                total=$((total + 1))
                ;;
            *)
                printf 'FAIL: unexpected SAM record: qname=<%s> flag=<%s>\n' \
                    "${qname}" "${flag}" >&2
                return 1
                ;;
        esac
    done < "${output}"

    if (( total != 4 )); then
        printf 'FAIL: expected 4 alignment records, found %s\n' "${total}" >&2
        return 1
    fi
    if (( p1_first != 1 || p1_second != 1 )); then
        printf 'FAIL: original pair1 was not preserved with flags 99/147 (99:%s 147:%s)\n' \
            "${p1_first}" "${p1_second}" >&2
        return 1
    fi
    if (( p2_first != 1 || p2_second != 1 )); then
        printf 'FAIL: duplicate pair2 was not marked with FLAG 0x400 (1123:%s 1171:%s)\n' \
            "${p2_first}" "${p2_second}" >&2
        return 1
    fi

    printf 'PASS: identical read pair marked duplicate with FLAG 0x400\n'
}

test_remove_dups() {
    local input="${WORK_DIR}/input.sam"
    local output="${WORK_DIR}/dedup.sam"
    local log="${WORK_DIR}/remove.log"
    local rc qname flag rest total=0 pair1_seen=0 pair2_seen=0

    create_sam "${input}"

    if "${BINARY}" -i "${input}" -o "${output}" -r > "${log}" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: samblaster --removeDups exited %s:\n' "${rc}" >&2
        cat "${log}" >&2
        return 1
    fi

    while IFS=$'\t' read -r qname flag rest; do
        case "${qname}" in
            @*) ;;
            pair1)
                pair1_seen=$((pair1_seen + 1))
                total=$((total + 1))
                ;;
            pair2)
                pair2_seen=$((pair2_seen + 1))
                ;;
            *)
                printf 'FAIL: unexpected SAM record: qname=<%s> flag=<%s>\n' \
                    "${qname}" "${flag}" >&2
                return 1
                ;;
        esac
    done < "${output}"

    if (( pair2_seen != 0 )); then
        printf 'FAIL: duplicate pair2 still present after -r removal\n' >&2
        return 1
    fi
    if (( pair1_seen != 2 || total != 2 )); then
        printf 'FAIL: expected only 2 non-duplicate alignments, found %s (pair1=%s)\n' \
            "${total}" "${pair1_seen}" >&2
        return 1
    fi

    printf 'PASS: --removeDups removes duplicate alignments from output\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi

    WORK_DIR="$(mktemp -d)"

    if ! test_mark_duplicates; then
        failures=$((failures + 1))
    fi
    if ! test_remove_dups; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
