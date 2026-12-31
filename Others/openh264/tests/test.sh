#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
        WORK_DIR=""
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version_metadata() {
    local pc_file="/usr/local/lib/pkgconfig/openh264.pc"
    local lib_file="/usr/local/lib/libopenh264.so.${EXPECTED_VERSION}"
    local line version="" rc

    if [[ ! -f "${pc_file}" ]]; then
        fail "pkg-config metadata not found: ${pc_file}"
        return 1
    fi

    while IFS= read -r line; do
        if [[ "${line}" == Version:* ]]; then
            version="${line#Version:}"
            break
        fi
    done < "${pc_file}"

    version="${version#"${version%%[![:space:]]*}"}"
    version="${version%"${version##*[![:space:]]}"}"

    if [[ -z "${version}" ]]; then
        fail "no Version field in ${pc_file}"
        return 1
    fi

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${version}>"
        return 1
    fi

    if [[ ! -f "${lib_file}" ]]; then
        fail "versioned shared library not found: ${lib_file}"
        return 1
    fi

    for bin in h264enc h264dec; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            fail "binary not found in PATH: ${bin}"
            return 1
        fi
    done

    printf 'PASS: exact version %s with versioned shared library and encoder/decoder binaries\n' "${version}"
}

test_encode_decode_roundtrip() {
    local width=32
    local height=32
    local frames=3
    local frame_size=$(( width * height * 3 / 2 ))
    local input_yuv="${WORK_DIR}/input.yuv"
    local bitstream="${WORK_DIR}/output.264"
    local decoded_yuv="${WORK_DIR}/decoded.yuv"
    local enc_cfg="${WORK_DIR}/welsenc.cfg"
    local layer_cfg="${WORK_DIR}/layer0.cfg"
    local output rc actual_size expected_size

    WORK_DIR="$(mktemp -d)"
    expected_size=$(( frame_size * frames ))

    if ! head -c "${expected_size}" /dev/zero > "${input_yuv}"; then
        fail "failed to create raw YUV input: ${input_yuv}"
        return 1
    fi

    cat > "${layer_cfg}" <<EOF
FrameWidth ${width}
FrameHeight ${height}
FrameRateOut 30
ProfileIdc 66
InitialQP 24
SpatialBitrate 100
MaxSpatialBitrate 0
SliceMode 0
SliceSize 1500
SliceNum 1
EOF

    cat > "${enc_cfg}" <<EOF
UsageType 0
SimulcastAVC 0
SourceWidth ${width}
SourceHeight ${height}
InputFile ${input_yuv}
OutputFile ${bitstream}
MaxFrameRate 30
FramesToBeEncoded ${frames}
TemporalLayerNum 1
IntraPeriod 0
SpsPpsIDStrategy 1
EnableFrameCropping 0
EntropyCodingModeFlag 0
MaxNalSize 0
ComplexityMode 0
LoopFilterDisableIDC 0
LoopFilterAlphaC0Offset 0
LoopFilterBetaOffset 0
MultipleThreadIdc 1
UseLoadBalancing 1
RCMode 0
TargetBitrate 100
MaxOverallBitrate 0
EnableFrameSkip 0
MaxQp 51
MinQp 0
EnableDenoise 0
EnableSceneChangeDetection 0
EnableBackgroundDetection 0
EnableAdaptiveQuantization 0
EnableLongTermReference 0
LtrMarkPeriod 30
PrefixNALAddingCtrl 0
NumLayers 1
LayerCfg ${layer_cfg}
EOF

    if output="$(h264enc "${enc_cfg}" 2>&1)"; then
        :
    else
        rc=$?
        fail "h264enc exited ${rc}: ${output}"
        return 1
    fi

    if [[ ! -s "${bitstream}" ]]; then
        fail "h264enc did not produce a non-empty H.264 bitstream: ${bitstream}"
        return 1
    fi

    if output="$(h264dec "${bitstream}" "${decoded_yuv}" 2>&1)"; then
        :
    else
        rc=$?
        fail "h264dec exited ${rc}: ${output}"
        return 1
    fi

    if [[ ! -f "${decoded_yuv}" ]]; then
        fail "h264dec did not create decoded output: ${decoded_yuv}"
        return 1
    fi

    actual_size="$(wc -c < "${decoded_yuv}" | tr -d '[:space:]')"
    if [[ "${actual_size}" != "${expected_size}" ]]; then
        fail "decoded frame data size mismatch: expected=<${expected_size}> actual=<${actual_size}>"
        return 1
    fi

    printf 'PASS: encoded %s frames and decoded %s bytes of raw YUV (%sx%s)\n' \
        "${frames}" "${actual_size}" "${width}" "${height}"
}

main() {
    local failures=0

    if ! test_version_metadata; then
        failures=$((failures + 1))
    fi
    if ! test_encode_decode_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
