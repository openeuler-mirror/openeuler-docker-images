#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="MCScanX"
PERL_TOOL="/opt/mcscanx/downstream_analyses/group_collinear_genes.pl"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

write_fixture() {
    local prefix="$1"

    cat > "${prefix}.gff" <<'EOF'
chr1	G01	1000	1500
chr1	G02	2000	2500
chr1	G03	3000	3500
chr1	G04	4000	4500
chr1	G05	5000	5500
chr1	G06	6000	6500
chr1	G07	7000	7500
chr1	G08	8000	8500
chr1	G09	9000	9500
chr1	G10	10000	10500
chr2	H01	1000	1500
chr2	H02	2000	2500
chr2	H03	3000	3500
chr2	H04	4000	4500
chr2	H05	5000	5500
chr2	H06	6000	6500
chr2	H07	7000	7500
chr2	H08	8000	8500
chr2	H09	9000	9500
chr2	H10	10000	10500
EOF

    cat > "${prefix}.blast" <<'EOF'
G01	H01	100.00	100	0	0	1	100	1	100	1e-50	200
G02	H02	100.00	100	0	0	1	100	1	100	1e-50	200
G03	H03	100.00	100	0	0	1	100	1	100	1e-50	200
G04	H04	100.00	100	0	0	1	100	1	100	1e-50	200
G05	H05	100.00	100	0	0	1	100	1	100	1e-50	200
G06	H06	100.00	100	0	0	1	100	1	100	1e-50	200
G07	H07	100.00	100	0	0	1	100	1	100	1e-50	200
G08	H08	100.00	100	0	0	1	100	1	100	1e-50	200
G09	H09	100.00	100	0	0	1	100	1	100	1e-50	200
G10	H10	100.00	100	0	0	1	100	1	100	1e-50	200
EOF
}

test_cli_usage() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    output="$("${BINARY}" -h 2>&1)"
    rc=$?
    if (( rc != 1 )); then
        printf 'FAIL: usage command exited %s, expected 1\n' "${rc}" >&2
        return 1
    fi
    if [[ "${output}" != *"[Usage]"* ]] || [[ "${output}" != *"MATCH_SIZE"* ]]; then
        printf 'FAIL: unexpected MCScanX usage output: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: MCScanX prints built-in usage interface\n'
}

test_collinearity_detection() {
    local prefix output rc collinearity pair_count

    prefix="${WORK_DIR}/pairwise"
    collinearity="${prefix}.collinearity"
    write_fixture "${prefix}"

    output="$("${BINARY}" -a "${prefix}" 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: MCScanX -a exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${collinearity}" ]]; then
        printf 'FAIL: expected output file missing or empty: %s\n' "${collinearity}" >&2
        return 1
    fi

    if ! grep -qF "## Alignment 0:" "${collinearity}"; then
        printf 'FAIL: no collinear block header in %s\n' "${collinearity}" >&2
        return 1
    fi
    if ! grep -qF "N=10 chr1&chr2 plus" "${collinearity}"; then
        printf 'FAIL: expected 10-anchor chr1&chr2 plus alignment\n' >&2
        return 1
    fi
    if ! grep -qF "# Number of collinear genes: 20, Percentage: 100.00" "${collinearity}"; then
        printf 'FAIL: unexpected collinear gene statistics\n' >&2
        return 1
    fi
    if ! grep -qF "# Number of all genes: 20" "${collinearity}"; then
        printf 'FAIL: unexpected total gene statistics\n' >&2
        return 1
    fi
    if ! grep -qE 'G01[[:space:]]+H01' "${collinearity}"; then
        printf 'FAIL: expected G01/H01 anchor pair in alignment\n' >&2
        return 1
    fi

    pair_count="$(grep -cE 'G[0-9][0-9][[:space:]]+H[0-9][0-9]' "${collinearity}")"
    if [[ "${pair_count}" != "10" ]]; then
        printf 'FAIL: expected 10 collinear gene pairs, got %s\n' "${pair_count}" >&2
        return 1
    fi

    printf 'PASS: MCScanX -a detects 10-gene collinear block and writes .collinearity\n'
}

test_default_mode_html() {
    local prefix output rc html_dir

    prefix="${WORK_DIR}/default"
    html_dir="${prefix}.html"
    write_fixture "${prefix}"

    output="$("${BINARY}" "${prefix}" 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: default MCScanX invocation exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -d "${html_dir}" ]]; then
        printf 'FAIL: expected multiple-alignment HTML directory missing: %s\n' "${html_dir}" >&2
        return 1
    fi
    if [[ ! -s "${html_dir}/chr1.html" ]]; then
        printf 'FAIL: expected chr1.html output missing or empty in %s\n' "${html_dir}" >&2
        return 1
    fi
    if [[ ! -s "${html_dir}/chr2.html" ]]; then
        printf 'FAIL: expected chr2.html output missing or empty in %s\n' "${html_dir}" >&2
        return 1
    fi
    if ! grep -qF "G01" "${html_dir}/chr1.html"; then
        printf 'FAIL: expected G01 row in chr1.html\n' >&2
        return 1
    fi
    if ! grep -qF "H01" "${html_dir}/chr2.html"; then
        printf 'FAIL: expected H01 row in chr2.html\n' >&2
        return 1
    fi

    printf 'PASS: default MCScanX invocation writes multiple-alignment HTML output\n'
}

test_negative_missing_input() {
    local prefix output rc

    prefix="${WORK_DIR}/missing_dir/sample"
    output="$("${BINARY}" "${prefix}" 2>&1)"
    rc=$?
    if (( rc == 0 )); then
        printf 'FAIL: MCScanX exited 0 for missing input/output directory %s\n' "${prefix}" >&2
        return 1
    fi
    if [[ "${output}" != *"Can't open"* ]]; then
        printf 'FAIL: expected open failure diagnostic, got: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: MCScanX rejects missing input/output directory with non-zero exit\n'
}

test_downstream_group_collinear() {
    local prefix collinearity grouped output rc line_count

    prefix="${WORK_DIR}/downstream"
    collinearity="${prefix}.collinearity"
    grouped="${WORK_DIR}/groups.txt"
    write_fixture "${prefix}"

    output="$("${BINARY}" -a "${prefix}" 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: MCScanX -a exited %s before downstream test: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    output="$(perl "${PERL_TOOL}" -i "${collinearity}" -o "${grouped}" 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: group_collinear_genes.pl exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ ! -s "${grouped}" ]]; then
        printf 'FAIL: expected grouped collinear output missing or empty: %s\n' "${grouped}" >&2
        return 1
    fi
    if ! grep -qF "G01" "${grouped}" || ! grep -qF "H01" "${grouped}"; then
        printf 'FAIL: expected G01/H01 collinear group in %s\n' "${grouped}" >&2
        return 1
    fi
    line_count="$(grep -cE '[^[:space:]]' "${grouped}")"
    if [[ "${line_count}" != "10" ]]; then
        printf 'FAIL: expected 10 grouped collinear pairs, got %s\n' "${line_count}" >&2
        return 1
    fi

    printf 'PASS: downstream Perl tool groups the 10 collinear gene pairs\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary work directory\n' >&2
        return 1
    fi

    if ! test_cli_usage; then
        failures=$((failures + 1))
    fi
    if ! test_collinearity_detection; then
        failures=$((failures + 1))
    fi
    if ! test_default_mode_html; then
        failures=$((failures + 1))
    fi
    if ! test_negative_missing_input; then
        failures=$((failures + 1))
    fi
    if ! test_downstream_group_collinear; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
