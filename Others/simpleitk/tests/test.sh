#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_version() {
    local output rc

    if output="$(python3 -c 'import SimpleITK as sitk; print(sitk.Version_VersionString())' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: SimpleITK version query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: SimpleITK version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_core_function() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
import os
import tempfile

import SimpleITK as sitk

img = sitk.Image([16, 16], sitk.sitkUInt8)
img[3, 4] = 13

thresholded = sitk.BinaryThreshold(img, 10, 20, 255)
assert thresholded.GetPixel(3, 4) == 255, "inside-threshold pixel was not kept"
assert thresholded.GetPixel(0, 0) == 0, "outside-threshold pixel was not zeroed"

with tempfile.TemporaryDirectory() as workdir:
    path = os.path.join(workdir, "roundtrip.mha")
    sitk.WriteImage(img, path)
    assert os.path.isfile(path), "image file was not written"
    restored = sitk.ReadImage(path)
    assert restored.GetSize() == (16, 16), "image size changed after round-trip"
    assert restored.GetPixelID() == img.GetPixelID(), "pixel type changed after round-trip"
    assert restored.GetPixel(3, 4) == 13, "pixel value changed after round-trip"
    assert sitk.Hash(img) == sitk.Hash(restored), "image hash changed after round-trip"

print("CORE_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: SimpleITK core image test exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "CORE_OK" ]]; then
        printf 'FAIL: unexpected SimpleITK core output: <%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: image threshold, write/read round-trip\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
