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

test_version() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in runtime image\n' >&2
        return 1
    fi

    if output="$(python3 -c 'import pandas; print(pandas.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pandas import/version command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: pandas version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact pandas version: %s\n' "${output}"
}

test_core_function() {
    local output rc expected

    WORK_DIR="$(mktemp -d)"
    expected="rows=3|cols=2|x=3|y=10|months=[1, 2]"

    if output="$(python3 - "${WORK_DIR}/roundtrip.csv" <<'PY' 2>&1
import sys

import pandas as pd

path = sys.argv[1]
df = pd.DataFrame({"k": ["x", "x", "y"], "v": [1, 2, 10]})
df.to_csv(path, index=False)

back = pd.read_csv(path)
grouped = back.groupby("k")["v"].sum().to_dict()
months = pd.to_datetime(["2024-01-15", "2024-02-20"]).month.tolist()
print(
    f"rows={len(back)}|cols={len(back.columns)}"
    f"|x={grouped['x']}|y={grouped['y']}|months={months}"
)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: pandas dataframe/csv/groupby command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: pandas core result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/roundtrip.csv" ]]; then
        printf 'FAIL: pandas to_csv did not write non-empty file: %s\n' \
            "${WORK_DIR}/roundtrip.csv" >&2
        return 1
    fi

    printf 'PASS: pandas dataframe csv roundtrip, groupby sum, and datetime parsing: %s\n' "${output}"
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
