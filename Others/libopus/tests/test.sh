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

test_pkgconfig_version() {
    local pkg_config output rc

    if command -v pkg-config >/dev/null 2>&1; then
        pkg_config="$(command -v pkg-config)"
    elif command -v pkgconf >/dev/null 2>&1; then
        pkg_config="$(command -v pkgconf)"
    else
        printf 'FAIL: pkg-config not found in runtime image\n' >&2
        return 1
    fi

    if output="$("${pkg_config}" --modversion opus 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --modversion opus exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: pkg-config opus version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: pkg-config reports exact opus version %s\n' "${output}"
}

test_codec_roundtrip() {
    local pkg_config cflags libs compile_output run_output rc version_line actual_version
    local expected_version_string="libopus ${EXPECTED_VERSION}"

    WORK_DIR="$(mktemp -d)"

    if command -v pkg-config >/dev/null 2>&1; then
        pkg_config="$(command -v pkg-config)"
    elif command -v pkgconf >/dev/null 2>&1; then
        pkg_config="$(command -v pkgconf)"
    else
        printf 'FAIL: pkg-config not found in runtime image\n' >&2
        return 1
    fi

    if cflags="$("${pkg_config}" --cflags opus 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --cflags opus exited %s: %s\n' \
            "${rc}" "${cflags}" >&2
        return 1
    fi

    if libs="$("${pkg_config}" --libs opus 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --libs opus exited %s: %s\n' \
            "${rc}" "${libs}" >&2
        return 1
    fi

    cat > "${WORK_DIR}/opus_roundtrip.c" <<'EOF'
#include <opus.h>
#include <stdio.h>
#include <stdlib.h>

int main(void)
{
    int err;
    int i;
    int frame;
    long energy = 0;
    unsigned char packet[4000];
    opus_int16 pcm[960];
    opus_int16 out[960];
    OpusEncoder *enc;
    OpusDecoder *dec;

    printf("VERSION:%s\n", opus_get_version_string());

    enc = opus_encoder_create(48000, 1, OPUS_APPLICATION_AUDIO, &err);
    if (enc == NULL || err != OPUS_OK) {
        fprintf(stderr, "opus_encoder_create failed: err=%d\n", err);
        return 1;
    }
    dec = opus_decoder_create(48000, 1, &err);
    if (dec == NULL || err != OPUS_OK) {
        fprintf(stderr, "opus_decoder_create failed: err=%d\n", err);
        opus_encoder_destroy(enc);
        return 1;
    }

    for (frame = 0; frame < 5; frame++) {
        opus_int32 len;
        int decoded;
        int channels;
        int spf;

        for (i = 0; i < 960; i++) {
            int phase = (i + frame * 64) % 96;
            int tri = phase < 48 ? phase : 96 - phase;
            pcm[i] = (opus_int16)((tri - 24) * 400);
        }

        len = opus_encode(enc, pcm, 960, packet, (opus_int32)sizeof(packet));
        if (len <= 0) {
            fprintf(stderr, "opus_encode frame %d failed: len=%d\n", frame, len);
            opus_decoder_destroy(dec);
            opus_encoder_destroy(enc);
            return 1;
        }

        channels = opus_packet_get_nb_channels(packet);
        spf = opus_packet_get_samples_per_frame(packet, 48000);
        if (channels != 1 || spf != 960) {
            fprintf(stderr, "packet metadata mismatch: channels=%d spf=%d\n",
                    channels, spf);
            opus_decoder_destroy(dec);
            opus_encoder_destroy(enc);
            return 1;
        }

        decoded = opus_decode(dec, packet, len, out, 960, 0);
        if (decoded != 960) {
            fprintf(stderr, "opus_decode frame %d failed: samples=%d\n",
                    frame, decoded);
            opus_decoder_destroy(dec);
            opus_encoder_destroy(enc);
            return 1;
        }
        for (i = 0; i < decoded; i++) {
            energy += abs((int)out[i]);
        }
    }

    opus_decoder_destroy(dec);
    opus_encoder_destroy(enc);

    if (energy <= 0) {
        fprintf(stderr, "decoded audio energy is zero\n");
        return 1;
    }

    printf("ROUNDTRIP_OK frames=5 samples=960 energy_nonzero=1\n");
    return 0;
}
EOF

    if ! compile_output="$(gcc -O2 -o "${WORK_DIR}/opus_roundtrip" \
        "${WORK_DIR}/opus_roundtrip.c" ${cflags} ${libs} 2>&1)"; then
        printf 'FAIL: compiling libopus roundtrip test failed: %s\n' \
            "${compile_output}" >&2
        return 1
    fi

    if run_output="$("${WORK_DIR}/opus_roundtrip" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: libopus roundtrip program exited %s: %s\n' \
            "${rc}" "${run_output}" >&2
        return 1
    fi

    version_line="$(printf '%s\n' "${run_output}" | grep '^VERSION:' | head -n 1)"
    if [[ -z "${version_line}" ]]; then
        printf 'FAIL: version string missing from roundtrip output: %s\n' \
            "${run_output}" >&2
        return 1
    fi
    actual_version="${version_line#VERSION:}"
    if [[ "${actual_version}" != "${expected_version_string}" ]]; then
        printf 'FAIL: runtime version string mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_version_string}" "${actual_version}" >&2
        return 1
    fi

    if ! printf '%s\n' "${run_output}" | grep -q '^ROUNDTRIP_OK frames=5 samples=960 energy_nonzero=1$'; then
        printf 'FAIL: codec roundtrip did not complete as expected: %s\n' \
            "${run_output}" >&2
        return 1
    fi

    printf 'PASS: %s encode/decode roundtrip succeeded\n' "${actual_version}"
}

main() {
    local failures=0

    if ! test_pkgconfig_version; then
        failures=$((failures + 1))
    fi
    if ! test_codec_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
