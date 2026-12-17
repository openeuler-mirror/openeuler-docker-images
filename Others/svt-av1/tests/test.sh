#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="SvtAv1EncApp"
WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc expected actual

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    actual="${output#SVT-AV1 v}"
    actual="${actual% (release)}"
    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> output=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" "${output}" >&2
        return 1
    fi

    expected="SVT-AV1 v${EXPECTED_VERSION} (release)"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: version format mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_encode_ivf() {
    local width height frames frame_size input output_file
    local enc_out rc input_size out_size magic fourcc w h count payload_size

    width=64
    height=64
    frames=2
    frame_size=$(( width * height * 3 / 2 ))
    input="${WORKDIR}/input.yuv"
    output_file="${WORKDIR}/output.ivf"

    dd if=/dev/zero of="${input}" bs="${frame_size}" count="${frames}" status=none
    input_size="$(stat -c %s "${input}")"
    if [[ "${input_size}" -ne $(( frame_size * frames )) ]]; then
        printf 'FAIL: could not create %s-byte raw YUV input (got %s)\n' \
            "$(( frame_size * frames ))" "${input_size}" >&2
        return 1
    fi

    if enc_out="$("${BINARY}" -i "${input}" -w "${width}" -h "${height}" \
        --crf 30 --preset 11 -b "${output_file}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: encode command exited %s: %s\n' \
            "${rc}" "${enc_out}" >&2
        return 1
    fi

    if [[ ! -s "${output_file}" ]]; then
        printf 'FAIL: encoder produced no output file: %s\n' "${enc_out}" >&2
        return 1
    fi

    out_size="$(stat -c %s "${output_file}")"
    if (( out_size <= 44 )); then
        printf 'FAIL: IVF output too small (%s bytes) to contain header and frame\n' \
            "${out_size}" >&2
        return 1
    fi

    magic="$(od -An -tx1 -N 4 "${output_file}" | tr -d ' \n')"
    if [[ "${magic}" != "444b4946" ]]; then
        printf 'FAIL: IVF magic mismatch: expected DKIF (444b4946), got <%s>\n' \
            "${magic}" >&2
        return 1
    fi

    fourcc="$(od -An -tx1 -j 8 -N 4 "${output_file}" | tr -d ' \n')"
    if [[ "${fourcc}" != "41563031" ]]; then
        printf 'FAIL: IVF fourcc mismatch: expected AV01 (41563031), got <%s>\n' \
            "${fourcc}" >&2
        return 1
    fi

    read -r w h < <(od -An -tu2 -j 12 -N 4 "${output_file}")
    if [[ "${w}" != "${width}" || "${h}" != "${height}" ]]; then
        printf 'FAIL: IVF dimensions mismatch: expected=%sx%s actual=%sx%s\n' \
            "${width}" "${height}" "${w}" "${h}" >&2
        return 1
    fi

    count="$(od -An -tu4 -j 24 -N 4 "${output_file}" | tr -d ' ')"
    if [[ "${count}" != "${frames}" ]]; then
        printf 'FAIL: IVF frame count mismatch: expected=%s actual=%s\n' \
            "${frames}" "${count}" >&2
        return 1
    fi

    payload_size="$(od -An -tu4 -j 32 -N 4 "${output_file}" | tr -d ' ')"
    if (( payload_size <= 0 )); then
        printf 'FAIL: first IVF frame payload is empty (size=%s)\n' \
            "${payload_size}" >&2
        return 1
    fi

    printf 'PASS: encoded %s frames into IVF (%sx%s, first frame payload %s bytes)\n' \
        "${frames}" "${w}" "${h}" "${payload_size}"
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/svt-av1-test.XXXXXX")"

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_encode_ivf; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
