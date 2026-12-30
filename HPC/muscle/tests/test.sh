#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="muscle"
WORK_DIR=""

cleanup() {
    if [ -n "${WORK_DIR}" ] && [ -d "${WORK_DIR}" ]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first_line version_token

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" -version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: muscle -version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ ! "${first_line}" =~ ^muscle[[:space:]]+([^[:space:]]+)[[:space:]]+\[([^]]*)\]$ ]]; then
        printf 'FAIL: unexpected muscle -version output: <%s>\n' "${output}" >&2
        return 1
    fi

    version_token="${BASH_REMATCH[1]}"
    if [[ "${version_token}" != "${EXPECTED_VERSION}.linux64" ]]; then
        printf 'FAIL: version mismatch: expected=<%s.linux64> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version_token}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version_token}"
}

test_align() {
    local input aligned stderr_file parse_out rc expected alen gaps

    WORK_DIR="$(mktemp -d)"
    input="${WORK_DIR}/input.fa"
    aligned="${WORK_DIR}/aligned.afa"
    stderr_file="${WORK_DIR}/align.stderr"
    parse_out="${WORK_DIR}/parsed.txt"

    cat > "${input}" <<'FASTA'
>seqA
ACDEFGHIK
>seqB
ACDFGHIK
>seqC
ACDEFGHIKLMN
FASTA

    if "${BINARY}" -align "${input}" -output "${aligned}" 2>"${stderr_file}"; then
        :
    else
        rc=$?
        printf 'FAIL: muscle -align exited %s: %s\n' \
            "${rc}" "$(cat "${stderr_file}")" >&2
        return 1
    fi

    if [ ! -s "${aligned}" ]; then
        printf 'FAIL: muscle -align did not create non-empty %s\n' "${aligned}" >&2
        return 1
    fi

    if ! awk '
        function flush(   n, g, ng, i) {
            if (name == "") return
            n = length(seq)
            if (n == 0) { print "EMPTY " name; bad = 1; return }
            if (alen == 0) alen = n
            else if (n != alen) { print "LENMISMATCH " name " " n " " alen; bad = 1 }
            g = seq
            gsub(/-/, "", g)
            printf "REC %s %s\n", name, g
            ng = 0
            for (i = 1; i <= n; i++) {
                if (substr(seq, i, 1) == "-") ng++
            }
            gaps += ng
            count++
        }
        /^>/ {
            flush()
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
            flush()
            if (bad) exit 1
            if (count != 3) { print "COUNT " count; exit 1 }
            printf "ALEN %d\n", alen
            printf "GAPS %d\n", gaps
        }
    ' "${aligned}" > "${parse_out}"; then
        printf 'FAIL: aligned output is not valid aligned FASTA: %s\n' \
            "$(tr '\n' ' ' < "${parse_out}")" >&2
        return 1
    fi

    for expected in \
        "REC seqA ACDEFGHIK" \
        "REC seqB ACDFGHIK" \
        "REC seqC ACDEFGHIKLMN"; do
        if ! grep -Fxq "${expected}" "${parse_out}"; then
            printf 'FAIL: alignment output missing expected record: %s\n' \
                "${expected}" >&2
            cat "${parse_out}" >&2
            return 1
        fi
    done

    alen="$(awk '$1 == "ALEN" { print $2 }' "${parse_out}")"
    gaps="$(awk '$1 == "GAPS" { print $2 }' "${parse_out}")"
    if [ "${alen}" -lt 12 ]; then
        printf 'FAIL: aligned length %s is shorter than longest input sequence 12\n' \
            "${alen}" >&2
        return 1
    fi
    if [ "${gaps}" -le 0 ]; then
        printf 'FAIL: alignment contains no gap columns despite differing input lengths\n' >&2
        return 1
    fi

    printf 'PASS: muscle -align produced a valid gapped alignment of 3 sequences\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_align; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
