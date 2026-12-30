#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BAYES_TYPER="bayesTyper"
BAYES_TYPER_TOOLS="bayesTyperTools"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

extract_version() {
    local output="$1"
    local line

    while IFS= read -r line; do
        if [[ "${line}" =~ You\ are\ using\ BayesTyper(Tools)?\ \(v([^\)\ ]+) ]]; then
            printf '%s\n' "${BASH_REMATCH[2]}"
            return 0
        fi
    done <<< "${output}"

    return 1
}

test_version() {
    local binary
    local output
    local rc
    local version

    for binary in "${BAYES_TYPER}" "${BAYES_TYPER_TOOLS}"; do
        if ! command -v "${binary}" >/dev/null 2>&1; then
            printf 'FAIL: binary not found in PATH: %s\n' "${binary}" >&2
            return 1
        fi

        if output="$("${binary}" 2>&1)"; then
            :
        else
            rc=$?
            printf 'FAIL: "%s" exited with status %s: %s\n' \
                "${binary}" "${rc}" "${output}" >&2
            return 1
        fi

        if ! version="$(extract_version "${output}")"; then
            printf 'FAIL: no BayesTyper version banner found in %s output:\n%s\n' \
                "${binary}" "${output}" >&2
            return 1
        fi

        if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
            printf 'FAIL: %s version mismatch: expected=<%s> actual=<%s>\n' \
                "${binary}" "${EXPECTED_VERSION}" "${version}" >&2
            return 1
        fi

        printf 'PASS: %s reports exact version: %s\n' "${binary}" "${version}"
    done
}

test_combine_vcf() {
    local input_vcf
    local output_prefix
    local output_file
    local expected_line
    local output
    local rc

    WORK_DIR="$(mktemp -d)"
    input_vcf="${WORK_DIR}/callset_a.vcf"
    output_prefix="${WORK_DIR}/combined"
    output_file="${output_prefix}.vcf"

    cat > "${input_vcf}" <<'EOF'
##fileformat=VCFv4.2
##contig=<ID=chr1,length=1000>
#CHROM	POS	ID	REF	ALT	QUAL	FILTER	INFO
chr1	10	.	A	G	.	.	.
EOF

    if output="$("${BAYES_TYPER_TOOLS}" combine \
        -v "callsetA:${input_vcf}" \
        -o "${output_prefix}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bayesTyperTools combine exited with status %s:\n%s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${output_file}" ]]; then
        printf 'FAIL: combine did not produce a non-empty output file: %s\n' \
            "${output_file}" >&2
        return 1
    fi

    expected_line=$'chr1\t10\t.\tA\tG\t.\t.\tACO=callsetA'
    if ! grep -Fxq "${expected_line}" "${output_file}"; then
        printf 'FAIL: combined VCF missing expected variant line\n' >&2
        printf '  expected: <%s>\n' "${expected_line}" >&2
        printf '  actual output:\n' >&2
        cat "${output_file}" >&2
        return 1
    fi

    if ! grep -Fq '##INFO=<ID=ACO' "${output_file}"; then
        printf 'FAIL: combined VCF missing ACO INFO descriptor\n' >&2
        cat "${output_file}" >&2
        return 1
    fi

    printf 'PASS: combine merged callset and wrote ACO-annotated variant\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_combine_vcf; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
