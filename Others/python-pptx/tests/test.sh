#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_version() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in runtime image\n' >&2
        return 1
    fi

    if output="$(python3 -c 'import pptx; print(pptx.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version import exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_create_and_read_back() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
import os
import tempfile
import zipfile

from pptx import Presentation

with tempfile.TemporaryDirectory() as tmpdir:
    path = os.path.join(tmpdir, "test.pptx")
    prs = Presentation()
    layout = prs.slide_layouts[0]
    slide = prs.slides.add_slide(layout)
    title = slide.shapes.title
    subtitle = slide.placeholders[1]
    title.text = "Hello, World!"
    subtitle.text = "python-pptx was here!"
    prs.save(path)

    assert os.path.isfile(path) and os.path.getsize(path) > 0, "saved pptx missing or empty"
    with zipfile.ZipFile(path) as archive:
        names = archive.namelist()
        assert "ppt/presentation.xml" in names, "presentation.xml missing from package"
        assert any(
            name.startswith("ppt/slides/slide") and name.endswith(".xml")
            for name in names
        ), "slide XML missing from package"

    loaded = Presentation(path)
    assert len(loaded.slides) == 1, "expected exactly one slide, got %d" % len(loaded.slides)
    texts = [
        shape.text_frame.text
        for shape in loaded.slides[0].shapes
        if shape.has_text_frame
    ]
    assert "Hello, World!" in texts, "title text not preserved: %r" % (texts,)
    assert "python-pptx was here!" in texts, "subtitle text not preserved: %r" % (texts,)
    print("READBACK_OK slides=%d" % len(loaded.slides))
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: create/read-back exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "READBACK_OK slides=1" ]]; then
        printf 'FAIL: unexpected create/read-back result: <%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: create, save, reopen and text read-back\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_create_and_read_back; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
