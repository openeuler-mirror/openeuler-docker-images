#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON="python3"
WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/python-docx-test.XXXXXX")"
trap 'rm -rf "${WORK_DIR}"' EXIT

test_version() {
    local output rc

    if output="$("${PYTHON}" -c 'import docx; print(docx.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: import docx exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_document_roundtrip() {
    local output rc
    local doc="${WORK_DIR}/demo.docx"

    output="$("${PYTHON}" - "${doc}" 2>&1 <<'PY'
import sys
from docx import Document

path = sys.argv[1]
document = Document()
document.add_heading("openEuler", level=1)
document.add_paragraph("It was a dark and stormy night.")
table = document.add_table(rows=2, cols=2)
table.cell(0, 0).text = "alpha"
table.cell(1, 1).text = "beta"
document.save(path)

loaded = Document(path)
texts = [p.text for p in loaded.paragraphs]
assert texts == ["openEuler", "It was a dark and stormy night."], texts
cells = [c.text for row in loaded.tables[0].rows for c in row.cells]
assert cells == ["alpha", "", "", "beta"], cells
print("ROUNDTRIP_OK")
PY
    )"
    rc=$?

    if (( rc != 0 )); then
        printf 'FAIL: document roundtrip exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "ROUNDTRIP_OK" ]]; then
        printf 'FAIL: unexpected roundtrip output: %s\n' "${output}" >&2
        return 1
    fi

    if [[ ! -s "${doc}" ]]; then
        printf 'FAIL: generated document is missing or empty: %s\n' "${doc}" >&2
        return 1
    fi

    printf 'PASS: create, save, and reload document\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_document_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
