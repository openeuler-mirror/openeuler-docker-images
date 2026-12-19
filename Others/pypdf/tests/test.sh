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

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        fail "python3 is not available in the runtime image"
        return 1
    fi

    if output="$(python3 -c "import pypdf; print(pypdf.__version__)" 2>&1)"; then
        :
    else
        rc=$?
        fail "pypdf version import exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: pypdf reports exact version %s\n' "${output}"
}

test_pdf_write_read_roundtrip() {
    local pdf_path output rc expected="pages=2"

    pdf_path="${WORK_DIR}/roundtrip.pdf"

    if output="$(python3 -c '
import sys
from pypdf import PdfReader, PdfWriter

pdf_path = sys.argv[1]
writer = PdfWriter()
writer.add_blank_page(width=200, height=300)
writer.add_blank_page(width=200, height=300)
writer.write(pdf_path)

reader = PdfReader(pdf_path)
if len(reader.pages) != 2:
    raise RuntimeError("unexpected page count: %d" % len(reader.pages))
print("pages=%d" % len(reader.pages))
' "${pdf_path}" 2>&1)"; then
        :
    else
        rc=$?
        fail "pypdf write/read round-trip exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        fail "round-trip result mismatch: expected=<${expected}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: pypdf PDF write/read round-trip preserved 2 pages\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/pypdf-tests.XXXXXX")"
    if [[ ! -d "${WORK_DIR}" ]]; then
        printf 'FAIL: cannot create temporary working directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_pdf_write_read_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
