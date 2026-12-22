#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON="python3"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local output rc

    if output="$("${PYTHON}" -c 'import PIL; print(PIL.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        fail "Pillow version query exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: exact version %s\n' "${output}"
}

test_image_roundtrip() {
    local output rc pycode

    WORK_DIR="$(mktemp -d /tmp/pillow-test.XXXXXX)" || {
        fail "cannot create temporary working directory"
        return 1
    }

    pycode='
from PIL import Image, ImageDraw, features

assert features.check("jpg"), "JPEG support is unavailable"
assert features.check("zlib"), "PNG support is unavailable"

im = Image.new("RGB", (64, 48), (12, 34, 56))
draw = ImageDraw.Draw(im)
draw.rectangle((8, 8, 40, 30), fill=(200, 100, 50))
im.save("example.png")
im.save("example.jpg", quality=95)

with Image.open("example.png") as loaded:
    assert loaded.size == (64, 48), loaded.size
    assert loaded.getpixel((0, 0)) == (12, 34, 56), loaded.getpixel((0, 0))
    assert loaded.getpixel((20, 20)) == (200, 100, 50), loaded.getpixel((20, 20))

with Image.open("example.jpg") as loaded:
    assert loaded.size == (64, 48), loaded.size

print("SMOKE_OK")
'

    if output="$(cd "${WORK_DIR}" && "${PYTHON}" -c "${pycode}" 2>&1)"; then
        :
    else
        rc=$?
        fail "Pillow image roundtrip exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "SMOKE_OK" ]]; then
        fail "unexpected smoke test output: <${output}>"
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/example.png" || ! -s "${WORK_DIR}/example.jpg" ]]; then
        fail "Pillow did not produce non-empty PNG and JPEG files"
        return 1
    fi

    printf 'PASS: PNG and JPEG create/save/load roundtrip\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_image_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
