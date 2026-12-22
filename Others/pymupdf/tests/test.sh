#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PDF_PATH=""
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out rc=0

    if out="$(python3 -c 'import pymupdf; print(pymupdf.__version__)' 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    if (( rc != 0 )); then
        printf 'FAIL: importing pymupdf and reading __version__ exited %s: %s\n' \
            "${rc}" "${out}" >&2
        return 1
    fi

    if [[ "${out}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${out}" >&2
        return 1
    fi

    printf 'PASS: exact pymupdf version: %s\n' "${out}"
}

test_config_command() {
    local out rc=0 expected_line

    if out="$(pymupdf-config 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    if (( rc != 0 )); then
        printf 'FAIL: pymupdf-config exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi

    expected_line="PyMuPDF version ${EXPECTED_VERSION} installed."
    if ! grep -Fxq -- "${expected_line}" <<< "${out}"; then
        printf 'FAIL: pymupdf-config missing exact line <%s>; output: %s\n' \
            "${expected_line}" "${out}" >&2
        return 1
    fi

    printf 'PASS: pymupdf-config reports installed version %s\n' "${EXPECTED_VERSION}"
}

test_core_function() {
    local out rc=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    fi
    PDF_PATH="${WORK_DIR}/core.pdf"

    if out="$(python3 - "${PDF_PATH}" <<'PY' 2>&1
import sys
import pymupdf

pdf_path = sys.argv[1]
expected_text = "PyMuPDF functional test"

doc = pymupdf.open()
page = doc.new_page()
page.insert_text((72, 72), expected_text)
doc.save(pdf_path)
doc.close()

doc = pymupdf.open(pdf_path)
text = doc[0].get_text()
if expected_text not in text:
    print("extracted text mismatch: %r" % text)
    sys.exit(1)
pixmap = doc[0].get_pixmap(dpi=72)
if pixmap.width <= 0 or pixmap.height <= 0:
    print("invalid pixmap size: %sx%s" % (pixmap.width, pixmap.height))
    sys.exit(1)
doc.close()
print("CORE_PDF_OK")
PY
)"; then
        rc=0
    else
        rc=$?
    fi

    if (( rc != 0 )); then
        printf 'FAIL: core PDF operation exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi

    if ! grep -Fxq -- "CORE_PDF_OK" <<< "${out}"; then
        printf 'FAIL: core PDF operation did not report success marker: %s\n' \
            "${out}" >&2
        return 1
    fi

    printf 'PASS: PDF creation, save, reopen, text extraction and rendering work\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_config_command; then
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
    return 0
}

main "$@"
