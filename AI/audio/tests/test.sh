#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_version() {
    local actual release rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in image\n' >&2
        return 1
    fi

    if actual="$(python3 -c 'import torchaudio; print(torchaudio.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: torchaudio version command exited %s: %s\n' \
            "${rc}" "${actual}" >&2
        return 1
    fi

    release="${actual%%+*}"
    if [[ "${release}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> release=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" "${release}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
}

test_resample() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
import math
import sys
import torch
import torchaudio

orig_freq = 16000
new_freq = 8000
num_frames = orig_freq
t = torch.arange(num_frames, dtype=torch.float32) / orig_freq
waveform = torch.sin(2.0 * math.pi * 440.0 * t).unsqueeze(0)

resampled = torchaudio.functional.resample(waveform, orig_freq, new_freq)
expected_shape = (1, num_frames * new_freq // orig_freq)
if tuple(resampled.shape) != expected_shape:
    print(f"FAIL: resample shape mismatch: expected=<{expected_shape}> actual=<{tuple(resampled.shape)}>", file=sys.stderr)
    sys.exit(1)
if not bool(torch.isfinite(resampled).all()):
    print("FAIL: resample output contains non-finite values", file=sys.stderr)
    sys.exit(1)

spectrum = torch.fft.rfft(resampled[0]).abs()
peak_bin = int(spectrum.argmax().item())
peak_hz = peak_bin * new_freq / resampled.shape[-1]
if abs(peak_hz - 440.0) > 1.0:
    print(f"FAIL: resample tone peak mismatch: expected~440Hz actual={peak_hz:.3f}Hz", file=sys.stderr)
    sys.exit(1)
peak_amp = float(resampled.abs().max().item())
if peak_amp < 0.9:
    print(f"FAIL: resample amplitude too low: {peak_amp:.4f}", file=sys.stderr)
    sys.exit(1)

print(f"PASS: resample 16000->8000Hz shape={tuple(resampled.shape)} peak={peak_hz:.1f}Hz amplitude={peak_amp:.3f}")
PY
)"; then
        printf '%s\n' "${output}"
    else
        rc=$?
        printf 'FAIL: resample functional test exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
}

test_mel_spectrogram() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
import math
import sys
import torch
import torchaudio

sample_rate = 16000
num_frames = sample_rate
t = torch.arange(num_frames, dtype=torch.float32) / sample_rate
waveform = torch.stack((
    torch.sin(2.0 * math.pi * 440.0 * t),
    torch.sin(2.0 * math.pi * 1000.0 * t),
))

transform = torchaudio.transforms.MelSpectrogram(
    sample_rate=sample_rate,
    n_fft=400,
    hop_length=160,
    n_mels=64,
    f_min=0.0,
    f_max=sample_rate / 2,
    power=2.0,
)
mel = transform(waveform)
expected_shape = (2, 64, 101)
if tuple(mel.shape) != expected_shape:
    print(f"FAIL: MelSpectrogram shape mismatch: expected=<{expected_shape}> actual=<{tuple(mel.shape)}>", file=sys.stderr)
    sys.exit(1)
if not bool(torch.isfinite(mel).all()):
    print("FAIL: MelSpectrogram output contains non-finite values", file=sys.stderr)
    sys.exit(1)
if bool((mel < 0).any()):
    print("FAIL: MelSpectrogram output contains negative power values", file=sys.stderr)
    sys.exit(1)

mean_energy = mel.mean(dim=-1)
low_peak = int(mean_energy[0].argmax().item())
high_peak = int(mean_energy[1].argmax().item())
if low_peak >= high_peak:
    print(f"FAIL: MelSpectrogram frequency mapping mismatch: 440Hz_peak=<{low_peak}> 1000Hz_peak=<{high_peak}>", file=sys.stderr)
    sys.exit(1)

print(f"PASS: MelSpectrogram shape={tuple(mel.shape)} 440Hz_peak={low_peak} 1000Hz_peak={high_peak}")
PY
)"; then
        printf '%s\n' "${output}"
    else
        rc=$?
        printf 'FAIL: MelSpectrogram functional test exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_resample; then
        failures=$((failures + 1))
    fi
    if ! test_mel_spectrogram; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
