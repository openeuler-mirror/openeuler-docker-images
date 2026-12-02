#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# meryl (marbl/meryl, built from the upstream "v<VERSION>" git tag) does not
# expose a clean semantic version.  AS_configure() handles only "--version"
# (double dash) and prints MERYL_UTILITY_VERSION, a git-describe style build
# string of the form "meryl <branch> +N changes (r<R> <commit-sha>)", not the
# "1.4.2" release tag.  The image version is therefore verified by the
# pipeline against the upstream tag/commit/artifact instead of in this script.
# Only real k-mer counting/query functionality is asserted here.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

MERYL_BIN="meryl"

# Reference sequence for the round-trip test: "ACGT" repeated 10 times (40 bp).
# With k=21 it yields exactly 40-21+1 = 20 k-mer instances and two distinct
# canonical 21-mers, each (after merging forward/reverse-complement) counted
# 10 times:
#   ACGTACGTACGTACGTACGTACGTACGTA + reverse-complement of its shifted twin
#   CGTACGTACGTACGTACGTACGTACGTAC + reverse-complement of its shifted twin
SEQ="ACGTACGTACGTACGTACGTACGTACGTACGTACGTACGT"
KMER_A="ACGTACGTACGTACGTACGTA"
KMER_C="CGTACGTACGTACGTACGTAC"

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_binary() {
    if ! command -v "${MERYL_BIN}" >/dev/null 2>&1; then
        echo "FAIL: ${MERYL_BIN} binary not found on PATH"
        return 1
    fi
    echo "PASS: ${MERYL_BIN} binary available"
}

test_core_function() {
    local rc
    local print_out
    local stat_out

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/meryl-test.XXXXXX")"

    printf '>test\n%s\n' "${SEQ}" > "${WORKDIR}/seq.fasta"

    # Count canonical 21-mers from the FASTA into a meryl database directory.
    if "${MERYL_BIN}" count k=21 "${WORKDIR}/seq.fasta" output "${WORKDIR}/db" \
            > "${WORKDIR}/count.stdout" 2> "${WORKDIR}/count.stderr"; then
        :
    else
        rc=$?
        echo "FAIL: meryl count exited ${rc}: $(cat "${WORKDIR}/count.stderr")"
        return 1
    fi

    # A meryl database is a directory carrying a 'merylIndex' file.
    if [ ! -f "${WORKDIR}/db/merylIndex" ]; then
        echo "FAIL: meryl database index not created (${WORKDIR}/db/merylIndex)"
        return 1
    fi

    # Read the k-mers back and verify exact canonical 21-mer identity + count.
    if print_out="$( "${MERYL_BIN}" print "${WORKDIR}/db" 2>/dev/null )"; then
        :
    else
        rc=$?
        echo "FAIL: meryl print exited ${rc}"
        return 1
    fi

    if ! printf '%s\n' "${print_out}" | grep -qF "$(printf '%s\t%s' "${KMER_A}" 10)"; then
        echo "FAIL: meryl print missing expected k-mer ${KMER_A}: ${print_out}"
        return 1
    fi
    if ! printf '%s\n' "${print_out}" | grep -qF "$(printf '%s\t%s' "${KMER_C}" 10)"; then
        echo "FAIL: meryl print missing expected k-mer ${KMER_C}: ${print_out}"
        return 1
    fi

    # Statistics must agree with the counted database (40 bp -> 20 21-mers).
    if stat_out="$( "${MERYL_BIN}" statistics "${WORKDIR}/db" 2>/dev/null )"; then
        :
    else
        rc=$?
        echo "FAIL: meryl statistics exited ${rc}"
        return 1
    fi

    if ! printf '%s\n' "${stat_out}" | grep -q "Number of 21-mers that are:"; then
        echo "FAIL: meryl statistics header missing: ${stat_out}"
        return 1
    fi
    if ! printf '%s\n' "${stat_out}" | grep -qE 'present[[:space:]]+20([[:space:]]|$)'; then
        echo "FAIL: meryl statistics did not report 20 present 21-mers: ${stat_out}"
        return 1
    fi

    echo "PASS: meryl count/print/statistics round-trip (40 bp -> 20 21-mers, 2 distinct)"
}

main() {
    local failures=0

    test_binary        || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"