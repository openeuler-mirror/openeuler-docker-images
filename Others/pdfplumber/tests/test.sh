#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""
PDF_FILE=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in runtime image\n' >&2
        return 1
    fi

    if output="$(python3 -c 'import pdfplumber; print(pdfplumber.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact pdfplumber version: %s\n' "${output}"
}

test_cli_text_extraction() {
    local output rc

    if ! command -v pdfplumber >/dev/null 2>&1; then
        printf 'FAIL: pdfplumber CLI not found in PATH\n' >&2
        return 1
    fi

    if output="$(pdfplumber "${PDF_FILE}" --format text 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pdfplumber CLI exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! "${output}" =~ Hello[[:space:]]+pdfplumber[[:space:]]+world ]]; then
        printf 'FAIL: CLI text output missing expected content; actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: pdfplumber CLI extracted expected text from PDF\n'
}

test_python_library_extraction() {
    local output rc expected="Hello pdfplumber world"

    if output="$(python3 - "${PDF_FILE}" 2>&1 <<'PY'
import sys
import pdfplumber

with pdfplumber.open(sys.argv[1]) as pdf:
    if len(pdf.pages) != 1:
        raise SystemExit("unexpected page count: %s" % len(pdf.pages))
    print(pdf.pages[0].extract_text())
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: pdfplumber library extraction exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: library extract_text mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: pdfplumber library extracted exact text from PDF\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: could not create temporary work directory\n' >&2
        return 1
    fi
    PDF_FILE="${WORK_DIR}/sample.pdf"

    if ! python3 - "${PDF_FILE}" <<'PY'
import sys

path = sys.argv[1]
content = b"BT /F1 18 Tf 72 720 Td (Hello pdfplumber world) Tj ET"
objects = [
    b"<< /Type /Catalog /Pages 2 0 R >>",
    b"<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
    b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] "
    b"/Resources << /Font << /F1 5 0 R >> >> /Contents 4 0 R >>",
    b"<< /Length " + str(len(content)).encode("ascii") + b" >>\nstream\n"
    + content + b"\nendstream",
    b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
]
data = bytearray(b"%PDF-1.4\n")
offsets = [0]
for idx, obj in enumerate(objects, start=1):
    offsets.append(len(data))
    data += ("%d 0 obj\n" % idx).encode("ascii")
    data += obj + b"\nendobj\n"
xref = len(data)
data += ("xref\n0 %d\n" % (len(objects) + 1)).encode("ascii")
data += b"0000000000 65535 f \n"
for off in offsets[1:]:
    data += ("%010d 00000 n \n" % off).encode("ascii")
data += (
    "trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n"
    % (len(objects) + 1, xref)
).encode("ascii")
with open(path, "wb") as handle:
    handle.write(data)
PY
    then
        printf 'FAIL: could not generate test PDF fixture\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_cli_text_extraction; then
        failures=$((failures + 1))
    fi
    if ! test_python_library_extraction; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
