#!/bin/bash
# KunpengTest: version-evidence=upstream
# GLEAN ships no version query command or version metadata inside the image;
# its version is expressed by the upstream release tarball used at build time.
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_DIR="/opt/glean"
DATA_DIR="${APP_DIR}/data"
SAMPLE_DAT="${DATA_DIR}/995283.dat"
GFF_OUT=""
GFF3_OUT=""
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/glean-test.XXXXXX")"
GFF_OUT="${WORK_DIR}/glean.gff"
GFF3_OUT="${WORK_DIR}/glean.gff3"

test_installation() {
    local bin path missing=0

    for bin in glean-dp glean-lca glean-overlap; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            printf 'FAIL: required GLEAN executable not found in PATH: %s\n' "${bin}" >&2
            missing=$((missing + 1))
            continue
        fi
        path="$(command -v "${bin}")"
        if [[ ! -x "${path}" ]]; then
            printf 'FAIL: GLEAN executable is not executable: %s\n' "${path}" >&2
            missing=$((missing + 1))
        fi
    done

    if (( missing > 0 )); then
        return 1
    fi

    if [[ ! -r "${SAMPLE_DAT}" ]]; then
        printf 'FAIL: bundled GLEAN sample input missing or unreadable: %s\n' "${SAMPLE_DAT}" >&2
        return 1
    fi

    printf 'PASS: GLEAN executables (%s, %s, %s) and sample data are installed\n' \
        "$(command -v glean-dp)" "$(command -v glean-lca)" "$(command -v glean-overlap)"
}

test_dp_gff() {
    local rc=0 output line diagnostics

    if glean-dp --gff --minlen 45 < "${SAMPLE_DAT}" > "${GFF_OUT}" 2>"${WORK_DIR}/gff.err"; then
        :
    else
        rc=$?
        diagnostics="$(sed -n '1,10p' "${WORK_DIR}/gff.err" 2>/dev/null)"
        printf 'FAIL: glean-dp --gff exited %s: %s\n' "${rc}" "${diagnostics}" >&2
        return 1
    fi

    if [[ ! -s "${GFF_OUT}" ]]; then
        printf 'FAIL: glean-dp --gff produced no output\n' >&2
        return 1
    fi

    if ! output="$(awk -F'\t' '
        NF != 9 { printf "line %d has %d columns instead of 9\n", NR, NF; bad = 1 }
        $1 != "995283" { printf "line %d reference is %s\n", NR, $1; bad = 1 }
        $2 != "GLEAN" { printf "line %d source is %s\n", NR, $2; bad = 1 }
        $3 == "mRNA" {
            mrna++
            if ($9 !~ /^GenePrediction GLEAN_[0-9][0-9][0-9][0-9][0-9]([ ;]|$)/) {
                printf "line %d mRNA group is <%s>\n", NR, $9; bad = 1
            }
            id = $9
            sub(/^GenePrediction /, "", id)
            sub(/[ ;].*/, "", id)
            if (id ~ /^GLEAN_[0-9][0-9][0-9][0-9][0-9]$/) {
                current_id = id
                current_start = $4
                current_end = $5
            } else {
                printf "line %d mRNA gene id is <%s>\n", NR, id; bad = 1
            }
            if ($5 - $4 + 1 < 45) {
                printf "line %d mRNA length %d is below minlen 45\n", NR, $5 - $4 + 1; bad = 1
            }
            if ($7 != "+" && $7 != "-") {
                printf "line %d mRNA strand is %s\n", NR, $7; bad = 1
            }
        }
        $3 == "CDS" {
            cds++
            if ($9 !~ /^GenePrediction GLEAN_[0-9][0-9][0-9][0-9][0-9]/) {
                printf "line %d CDS group is <%s>\n", NR, $9; bad = 1
            }
            cid = $9
            sub(/^GenePrediction /, "", cid)
            sub(/[ ;].*/, "", cid)
            if (cid !~ /^GLEAN_[0-9][0-9][0-9][0-9][0-9]$/) {
                printf "line %d CDS attributes are <%s>\n", NR, $9; bad = 1
            }
            if (current_id != "" && cid != current_id) {
                printf "line %d CDS %s is not grouped under mRNA %s\n", NR, cid, current_id; bad = 1
            }
            if (current_id != "" && ($4 < current_start || $5 > current_end)) {
                printf "line %d CDS %d-%d lies outside mRNA %d-%d\n", NR, $4, $5, current_start, current_end; bad = 1
            }
        }
        END {
            if (mrna == 0) { printf "no mRNA records produced\n"; bad = 1 }
            if (cds == 0) { printf "no CDS records produced\n"; bad = 1 }
            if (cds < mrna) { printf "CDS count %d is less than mRNA count %d\n", cds, mrna; bad = 1 }
            if (!bad) printf "genes=%d cds=%d\n", mrna, cds
            exit bad
        }
    ' "${GFF_OUT}")"; then
        printf 'FAIL: glean-dp --gff produced invalid GFF2 output: %s\n' "${output}" >&2
        diagnostics="$(sed -n '1,5p' "${GFF_OUT}" 2>/dev/null)"
        printf 'first output lines:\n%s\n' "${diagnostics}" >&2
        return 1
    fi

    line="$(sed -n '1p' "${GFF_OUT}")"
    if [[ "${line}" != *$'\tGLEAN\tmRNA\t'* ]]; then
        printf 'FAIL: first GFF2 record is not a GLEAN mRNA: %s\n' "${line}" >&2
        return 1
    fi

    printf 'PASS: glean-dp generated valid GFF2 gene predictions (%s)\n' "${output}"
}

test_dp_gff3() {
    local rc=0 output diagnostics

    if glean-dp --gff3 --minlen 45 < "${SAMPLE_DAT}" > "${GFF3_OUT}" 2>"${WORK_DIR}/gff3.err"; then
        :
    else
        rc=$?
        diagnostics="$(sed -n '1,10p' "${WORK_DIR}/gff3.err" 2>/dev/null)"
        printf 'FAIL: glean-dp --gff3 exited %s: %s\n' "${rc}" "${diagnostics}" >&2
        return 1
    fi

    if [[ ! -s "${GFF3_OUT}" ]]; then
        printf 'FAIL: glean-dp --gff3 produced no output\n' >&2
        return 1
    fi

    if [[ "$(sed -n '1p' "${GFF3_OUT}")" != "##gff-version 3" ]]; then
        printf 'FAIL: GFF3 output does not start with ##gff-version 3: %s\n' \
            "$(sed -n '1p' "${GFF3_OUT}")" >&2
        return 1
    fi

    if ! output="$(awk -F'\t' '
        NR == 1 && $0 == "##gff-version 3" { next }
        $0 ~ /^#/ { next }
        NF != 9 { printf "line %d has %d columns instead of 9\n", NR, NF; bad = 1; next }
        $1 != "995283" { printf "line %d reference is %s\n", NR, $1; bad = 1 }
        $2 != "GLEAN" { printf "line %d source is %s\n", NR, $2; bad = 1 }
        $3 == "mRNA" {
            mrna++
            if ($9 !~ /^ID=GLEAN_[0-9][0-9][0-9][0-9][0-9](;|$)/) {
                printf "line %d mRNA attributes are <%s>\n", NR, $9; bad = 1
            }
            id = $9
            sub(/^ID=/, "", id)
            sub(/;.*/, "", id)
            ids[id] = 1
        }
        $3 == "CDS" {
            cds++
            if ($9 !~ /^Parent=GLEAN_[0-9][0-9][0-9][0-9][0-9](;|$)/) {
                printf "line %d CDS attributes are <%s>\n", NR, $9; bad = 1
            }
            parent = $9
            sub(/^Parent=/, "", parent)
            sub(/;.*/, "", parent)
            parents[parent] = 1
        }
        END {
            if (mrna == 0) { printf "no mRNA records produced\n"; bad = 1 }
            if (cds == 0) { printf "no CDS records produced\n"; bad = 1 }
            for (p in parents) {
                if (!(p in ids)) {
                    printf "CDS parent %s has no matching mRNA ID\n", p; bad = 1
                }
            }
            if (!bad) printf "genes=%d cds=%d\n", mrna, cds
            exit bad
        }
    ' "${GFF3_OUT}")"; then
        printf 'FAIL: glean-dp --gff3 produced invalid GFF3 output: %s\n' "${output}" >&2
        diagnostics="$(sed -n '1,5p' "${GFF3_OUT}" 2>/dev/null)"
        printf 'first output lines:\n%s\n' "${diagnostics}" >&2
        return 1
    fi

    printf 'PASS: glean-dp generated valid GFF3 gene predictions (%s)\n' "${output}"
}

main() {
    local failures=0

    if ! test_installation; then
        failures=$((failures + 1))
    fi
    if ! test_dp_gff; then
        failures=$((failures + 1))
    fi
    if ! test_dp_gff3; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
