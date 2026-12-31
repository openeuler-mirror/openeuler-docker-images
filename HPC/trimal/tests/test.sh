#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="trimal"
WORK_DIR=""

cleanup() {
    if [ -n "${WORK_DIR}" ] && [ -d "${WORK_DIR}" ]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc version_token

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: trimal --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" =~ trimAl[[:space:]]+v([0-9]+\.[0-9]+)\.rev([0-9]+) ]]; then
        version_token="${BASH_REMATCH[1]}.${BASH_REMATCH[2]}"
    elif [[ "${output}" =~ trimAl[[:space:]]+v([0-9]+\.[0-9]+\.[0-9]+) ]]; then
        version_token="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected trimal --version output: <%s>\n' "${output}" >&2
        return 1
    fi

    if [[ "${version_token}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version_token}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version_token}"
}

test_trimming() {
    local input trimmed stderr_file rc records

    WORK_DIR="$(mktemp -d)"
    input="${WORK_DIR}/input.fa"
    trimmed="${WORK_DIR}/trimmed.fa"
    stderr_file="${WORK_DIR}/trim.stderr"

    cat > "${input}" <<'FASTA'
>seq1
ACGTACGT
>seq2
ACGTACGT
>seq3
ACGT----
>seq4
ACGT----
FASTA

    if "${BINARY}" -in "${input}" -out "${trimmed}" -gt 0.8 -cons 0 2>"${stderr_file}"; then
        :
    else
        rc=$?
        printf 'FAIL: trimal exited %s: %s\n' \
            "${rc}" "$(cat "${stderr_file}")" >&2
        return 1
    fi

    if [ ! -s "${trimmed}" ]; then
        printf 'FAIL: trimal did not create non-empty %s\n' "${trimmed}" >&2
        return 1
    fi

    if ! records="$(awk '
        /^>/ {
            if (name != "") printf "%s=%s\n", name, seq
            name = substr($0, 2)
            sub(/[ \t].*$/, "", name)
            seq = ""
            next
        }
        {
            line = $0
            gsub(/[ \t\r]/, "", line)
            seq = seq line
        }
        END {
            if (name != "") printf "%s=%s\n", name, seq
        }
    ' "${trimmed}")"; then
        printf 'FAIL: unable to parse trimmed output\n' >&2
        return 1
    fi

    for expected in seq1=ACGT seq2=ACGT seq3=ACGT seq4=ACGT; do
        if ! grep -Fxq "${expected}" <<< "${records}"; then
            printf 'FAIL: trimmed output missing expected record: %s\n' \
                "${expected}" >&2
            printf '%s\n' "${records}" >&2
            return 1
        fi
    done

    printf 'PASS: trimal trimmed gap-rich columns correctly\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_trimming; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
