#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_version() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in runtime image\n' >&2
        return 1
    fi

    if output="$(python3 -c 'import openpyxl; print(openpyxl.__version__)' 2>&1)"; then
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

from openpyxl import Workbook, load_workbook

with tempfile.TemporaryDirectory() as tmpdir:
    path = os.path.join(tmpdir, "test.xlsx")
    wb = Workbook()
    ws = wb.active
    ws["A1"] = 42
    ws.append([1, 2, 3])
    wb.save(path)

    assert os.path.isfile(path) and os.path.getsize(path) > 0, "saved xlsx missing or empty"
    loaded = load_workbook(path)
    sheet = loaded.active
    assert sheet["A1"].value == 42, "A1 value not preserved: %r" % (sheet["A1"].value,)
    assert [sheet.cell(row=2, column=i).value for i in range(1, 4)] == [1, 2, 3], "appended row not preserved"
    print("READBACK_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: create/read-back exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "READBACK_OK" ]]; then
        printf 'FAIL: unexpected create/read-back result: <%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: create, save, reopen and cell read-back\n'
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
