#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PILON_BIN="pilon"
GENOME_SEQ="ACGTACGTTAGCGCTAGCTAGGCTAGCATCGATCGTAGCTAGCATCGATGCTAGCTAGCATGCTAGCTAGCATCGATCGTAGCTAGCTAGCATCGATCGTAGCATGCTAGCTAGCATCGATCGTAGCTAGCTAGCATCGATCGTAGCATGCTAGCTAGCATCGATCGTAGCTAGCATCGATCGTAGCTAGCTAGCATCGATCGATCGATCGTAGCTAGCATCGATCGTAGCTAGCATGCTAGCTAGCATCGATCGTAGCTAGCTAGCATCGATCGTAG"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

write_fixtures() {
    local dir="$1"

    printf '>chr1\n%s\n' "${GENOME_SEQ}" > "${dir}/genome.fa"

    base64 -d > "${dir}/frags.bam" <<'BAM_B64'
H4sIBAAAAAAA/wYAQkMCAIUEzds9SxxBGAfwlSSFNoFwBG2EEIsrknCzb7MrFnqIGGKMQZIijQQTSJoEJF/gDsHGJgRs0tjY2NjY2EggTZo0afJxzN7szmjwmRdwffw/cre7g/D8ij8zu+xcf+H52KMoiuaXF8dfr86KJ/n4+ovZzc+ft959/PT2y/uJ+fWX4+urs5sftsT4yupsLIuJser/71Sf0Vh0v7oaRHVNVJ9bc0/vjUWb0VwzNqw+x9Vnqxf9uBVF/f6gP1jsdh4MF4bLHXXc7o6O6nv6ChWEEAiIGAGRMCHuEogdjUgVoupUMSZnJmcG9bGvjvX3jK+Rq4IQGQIiR0BIJkSHQOxqRKEQ1kyqUV8jVwUhymtGDC8gbtsQogehEEyKKULx1SiaSdMWSzXq6+SqMEUCoUghFBmTYppQ7BlFPXFag9m56joWppAQigJCUTIpHhKK71oR13OnNZhXXsvCFAJCEUMoEiZFl1DsG0Vzy2kLZmurmVuRQShyCIVkUjwmFAdGUc+d1mBOzmz3J32dXBWmKBEUSQ9CIZgUMaE4NIp67rQGc3E06uvkqjBFAqFIIRQZk0ISiiOjyJvVzBJMde7r5KowhYRQFBCKkkkxRyiOtSKt505rMNW5r5OrwhQCQhFDKBImxQKhODGK5pndFkw16uvkqjBFBqHIIRSSSbFEKE6Nop47rcFUo75OrgpTlAiKrAehEEyKZ4Tip1HUc6c1mK2tZm5FAqFIIRQZk2KNUPwyCvOiiA5ma6uZWyEhFAWEomRSvCIUv7Ui711czS4Hs7XVzK0QEIoYQpEwKd4Qij9GkZ6vZlQwq7MH275OrgpTZBCKHEIhmRQbhOKvURTNamYJphr1dXJVmKJEUMgehEJcs0JvfBhp6o0P34xitFVo5ezsrNmldR7Ei/Fs4+Y3CCEQEDECImFC7BCIuxqhb791CM+j2c6NbxAiQ0DkCAjJhNglEB2NqJcPayavfNMbhCivGaHn7RHitg3R7NK6aYVgUnwlFFNGoXdpWWI5OmvlnZ1bkUAoUghFxqTYIxTTRpE365glmOrP18lVYQoJoSggFCWT4juheKgVZpeWJZjqytfJVWEKAaGIIRQJk2KfUHSNop47rcFUo75OrgpTZBCKHEIhmRQHhOKxUTS7tGzBVOe+Tq4KU5QICr1L64YVgklxSChio/j/Yf1SMNXR18lVYYoEQpFCKDImxRGhkEZx8YGdCKY6+jq5KkwhIRQFhKJkUhwTijmtSM0zOx3M7ugp2tfJVWEKAaGIIRQJk+KEUCwYhdmlRQdTPUX7OrkqTJFBKHIIhWRSnBKKJaPQz+yWYKorXydXhSlKBEXWg1AIJsVPQvHMKPQuLUsw1ZWvk6vCFAmEIoVQZEyKX4RizSjMMzsdTHXl6+SqMIWEUBQQipJJ8ZtQvNKKXP+yyhLMQVurmVshIBQxhCJhUvwhFG+Mop47rcFsbTVzKzIIRQ6hkEyKv4RiwyjML6voYLa2mrkVJYJCXnpXdCOKS++KWlb8A8rejYeRSwAAH4sIBAAAAAAA/wYAQkMCABsAAwAAAAAAAAAAAA==
BAM_B64

    base64 -d > "${dir}/frags.bai" <<'BAI_B64'
QkFJAQEAAAACAAAASRIAAAEAAABFAAAAAAAAAJFLAAAAAAAASpIAAAIAAABFAAAAAAAAAJFLAAAAAAAAkAAAAAAAAAAAAAAAAAAAAAEAAABFAAAAAAAAAAAAAAAAAAAA
BAI_B64
}

test_version() {
    local output rc version

    if ! command -v "${PILON_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${PILON_BIN}" >&2
        return 1
    fi

    if output="$("${PILON_BIN}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pilon --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "Pilon version "* ]]; then
        printf 'FAIL: unexpected version output: %s\n' "${output}" >&2
        return 1
    fi

    version="${output#Pilon version }"
    version="${version%% *}"

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> full=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version}"
}

test_variant_correction() {
    local output rc fasta changes vcf seq expected
    local variant_line chrom pos vid ref alt qual filter rest

    WORK_DIR="$(mktemp -d)"
    write_fixtures "${WORK_DIR}"

    if output="$("${PILON_BIN}" \
        --genome "${WORK_DIR}/genome.fa" \
        --frags "${WORK_DIR}/frags.bam" \
        --outdir "${WORK_DIR}/out" \
        --output improved \
        --changes --vcf 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pilon run exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    fasta="${WORK_DIR}/out/improved.fasta"
    changes="${WORK_DIR}/out/improved.changes"
    vcf="${WORK_DIR}/out/improved.vcf"

    for file in "${fasta}" "${changes}" "${vcf}"; do
        if [[ ! -s "${file}" ]]; then
            printf 'FAIL: expected non-empty output file missing: %s\n' "${file}" >&2
            printf 'pilon output: %s\n' "${output}" >&2
            return 1
        fi
    done

    if ! grep -Fqx 'chr1:101 chr1_pilon:101 A G' "${changes}"; then
        printf 'FAIL: expected SNP change chr1:101 A->G missing from changes file\n' >&2
        printf 'changes file content:\n%s\n' "$(cat "${changes}")" >&2
        return 1
    fi

    seq="$(tail -n +2 "${fasta}" | tr -d '\n')"
    expected="${GENOME_SEQ:0:100}G${GENOME_SEQ:101}"
    if [[ "${seq}" != "${expected}" ]]; then
        printf 'FAIL: corrected FASTA sequence mismatch: expected length %s actual length %s\n' \
            "${#expected}" "${#seq}" >&2
        return 1
    fi

    variant_line="$(grep -E '^chr1[[:space:]]+101[[:space:]]' "${vcf}" | head -n 1)"
    if [[ -z "${variant_line}" ]]; then
        printf 'FAIL: no VCF record at chr1:101\n' >&2
        return 1
    fi
    IFS=$'\t' read -r chrom pos vid ref alt qual filter rest <<< "${variant_line}"
    if [[ "${chrom}" != "chr1" || "${pos}" != "101" || "${ref}" != "A" || "${alt}" != "G" || "${filter}" != "PASS" ]]; then
        printf 'FAIL: unexpected VCF variant record: %s\n' "${variant_line}" >&2
        return 1
    fi

    printf 'PASS: Pilon corrected chr1:101 A->G and wrote FASTA, changes and VCF outputs\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_variant_correction; then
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
