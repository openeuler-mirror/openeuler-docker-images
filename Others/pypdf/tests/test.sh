#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON="python3"
WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local output rc

    if output="$("${PYTHON}" -c "import pypdf; print(pypdf.__version__)" 2>&1)"; then
        :
    else
        rc=$?
        fail "import pypdf exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: exact version %s\n' "${output}"
}

test_core_function() {
    local output rc

    WORKDIR="$(mktemp -d /tmp/pypdf-test.XXXXXX)" || {
        fail "cannot create temporary working directory"
        return 1
    }

    if output="$("${PYTHON}" - "${WORKDIR}" 2>&1 <<'PY'
import sys
from pypdf import PdfReader, PdfWriter

out = sys.argv[1] + "/roundtrip.pdf"
writer = PdfWriter()
writer.add_blank_page(width=200, height=200)
with open(out, "wb") as f:
    writer.write(f)

reader = PdfReader(out)
assert len(reader.pages) == 1, len(reader.pages)
assert float(reader.pages[0].mediabox.width) == 200.0
assert float(reader.pages[0].mediabox.height) == 200.0
print("roundtrip ok")
PY
)"; then
        :
    else
        rc=$?
        fail "PDF round-trip exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "roundtrip ok" ]]; then
        fail "unexpected round-trip output: ${output}"
        return 1
    fi

    printf 'PASS: PDF write and read round-trip\n'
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
