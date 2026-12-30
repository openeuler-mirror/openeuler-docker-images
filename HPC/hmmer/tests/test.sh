#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output line version=""

    if ! command -v hmmsearch >/dev/null 2>&1; then
        printf 'FAIL: hmmsearch binary not found in PATH\n' >&2
        return 1
    fi

    if ! output="$(hmmsearch -h 2>&1)"; then
        printf 'FAIL: hmmsearch -h failed: %s\n' "${output}" >&2
        return 1
    fi

    line="$(grep -m1 '^# HMMER ' <<< "${output}")"
    if [[ "${line}" =~ ^#\ HMMER\ ([^[:space:]]+) ]]; then
        version="${BASH_REMATCH[1]}"
    fi

    if [[ -z "${version}" ]]; then
        printf 'FAIL: could not parse HMMER version from banner: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" >&2
        return 1
    fi

    printf 'PASS: exact HMMER version %s\n' "${version}"
}

test_hmmbuild_and_search() {
    local rc output

    WORK_DIR="$(mktemp -d)"

    cat > "${WORK_DIR}/msa.fa" <<'EOF'
>seq1
ACDEFGHIKLMNPQRSTVWYACDEFGHIKLMNPQRSTVWY
>seq2
ACDEFGHIKLMNPQRSTVWYACDEFGHIKLMNPQRSTVWY
>seq3
ACDEYGHIKLMNPQRSTVWYACDEFGHIKLMNPQRSTVWY
>seq4
ACDEFGHIKLMNPQRSTVWYACDEYGHIKLMNPQRSTVWY
EOF

    cat > "${WORK_DIR}/targets.fa" <<'EOF'
>target_hit
ACDEFGHIKLMNPQRSTVWYACDEFGHIKLMNPQRSTVWY
>target_decoy
GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG
EOF

    if output="$(hmmbuild -n model_name "${WORK_DIR}/model.hmm" "${WORK_DIR}/msa.fa" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: hmmbuild exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/model.hmm" ]]; then
        printf 'FAIL: hmmbuild did not produce a non-empty HMM file\n' >&2
        return 1
    fi

    if output="$(hmmstat "${WORK_DIR}/model.hmm" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: hmmstat exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -q 'model_name' <<< "${output}"; then
        printf 'FAIL: hmmstat output did not list model_name: %s\n' "${output}" >&2
        return 1
    fi

    if output="$(hmmsearch --tblout "${WORK_DIR}/hits.tbl" -o "${WORK_DIR}/search.out" \
        "${WORK_DIR}/model.hmm" "${WORK_DIR}/targets.fa" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: hmmsearch exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -q 'target_hit' "${WORK_DIR}/hits.tbl"; then
        printf 'FAIL: hmmsearch did not report target_hit in tabular output\n' >&2
        return 1
    fi

    if ! grep -q 'model_name' "${WORK_DIR}/search.out"; then
        printf 'FAIL: hmmsearch output did not reference query model_name\n' >&2
        return 1
    fi

    printf 'PASS: hmmbuild built model and hmmsearch detected target_hit\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_hmmbuild_and_search; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
