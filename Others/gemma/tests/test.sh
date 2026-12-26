#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="gemma"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first_line actual

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: gemma --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" =~ ^GEMMA[[:space:]]+([^[:space:]]+)[[:space:]]+\( ]]; then
        actual="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected gemma --version header: %s\n' "${first_line}" >&2
        return 1
    fi

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: gemma reports exact version %s\n' "${actual}"
}

test_relatedness_matrix() {
    local geno pheno outdir prefix output rc matrix logfile

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/gemma-test.XXXXXX")"
    geno="${WORK_DIR}/geno.txt"
    pheno="${WORK_DIR}/pheno.txt"
    outdir="${WORK_DIR}/out"
    prefix="kin"
    mkdir -p "${outdir}"

    printf 'snp1 A G 0 1 2 0\nsnp2 A G 0 2 1 2\nsnp3 A G 0 0 1 2\n' > "${geno}"
    printf '1\n2\n3\n4\n' > "${pheno}"

    if output="$("${BINARY}" -g "${geno}" -p "${pheno}" -gk 1 \
            -outdir "${outdir}" -o "${prefix}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: gemma -gk exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    matrix="${outdir}/${prefix}.cXX.txt"
    logfile="${outdir}/${prefix}.log.txt"

    if [[ ! -s "${matrix}" ]]; then
        printf 'FAIL: relatedness matrix not written: %s\n' "${matrix}" >&2
        return 1
    fi
    if [[ ! -s "${logfile}" ]]; then
        printf 'FAIL: log file not written: %s\n' "${logfile}" >&2
        return 1
    fi

    if ! awk '
        BEGIN {
            expected[0,0]=0.8958333333; expected[0,1]=-0.1875;
            expected[0,2]=-0.2708333333; expected[0,3]=-0.4375;
            expected[1,0]=-0.1875; expected[1,1]=0.3958333333;
            expected[1,2]=-0.0208333333; expected[1,3]=-0.1875;
            expected[2,0]=-0.2708333333; expected[2,1]=-0.0208333333;
            expected[2,2]=0.5625; expected[2,3]=-0.2708333333;
            expected[3,0]=-0.4375; expected[3,1]=-0.1875;
            expected[3,2]=-0.2708333333; expected[3,3]=0.8958333333;
            bad=0;
        }
        {
            if (NF != 4) {
                printf "row %d has %d columns\n", NR, NF > "/dev/stderr";
                bad=1;
                next;
            }
            for (j=1; j<=4; j++) {
                v = $j + 0;
                d = v - expected[NR-1,j-1];
                if (d<0) d=-d;
                if (d>1e-6) {
                    printf "entry (%d,%d): expected=%s actual=%s\n", NR-1, j-1, expected[NR-1,j-1], $j > "/dev/stderr";
                    bad=1;
                }
            }
        }
        END {
            if (NR != 4) {
                printf "expected 4 rows, got %d\n", NR > "/dev/stderr";
                bad=1;
            }
            if (bad) exit 1;
        }
    ' "${matrix}"; then
        printf 'FAIL: relatedness matrix values do not match centered XX^T/p\n' >&2
        return 1
    fi

    if ! grep -q '^## number of analyzed individuals = 4$' "${logfile}"; then
        printf 'FAIL: log does not report 4 analyzed individuals\n' >&2
        return 1
    fi
    if ! grep -q '^## number of analyzed SNPs/var = 3$' "${logfile}"; then
        printf 'FAIL: log does not report 3 analyzed SNPs\n' >&2
        return 1
    fi

    printf 'PASS: computed centered relatedness matrix from BIMBAM genotypes and phenotype\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_relatedness_matrix; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
