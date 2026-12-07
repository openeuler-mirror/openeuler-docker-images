#!/bin/bash
# Functional smoke test for the xlite image.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# Each case prints exactly one PASS/FAIL line.

set -uo pipefail

failures=0

check_xlite_libs() {
    python3 - <<'PY'
import importlib.util
import pathlib
import sys

spec = importlib.util.find_spec("xlite")
if spec is None or not spec.submodule_search_locations:
    print("xlite package not found")
    sys.exit(1)

lib = pathlib.Path(list(spec.submodule_search_locations)[0]) / "lib"
needed = [
    "libxlite.so",
    "libxlite_kernels_common_npu.so",
    "libxlite_kernels_bf16_npu.so",
    "libxlite_kernels_f16_npu.so",
]
missing = [name for name in needed if not (lib / name).is_file()]
if missing:
    print(f"missing xlite shared libraries in {lib}: {missing}")
    sys.exit(1)
PY
}

check_sparse_mla_default() {
    [ "${XLITE_SPARSE_MLA:-}" = "1" ] || {
        echo "XLITE_SPARSE_MLA=${XLITE_SPARSE_MLA:-<unset>}, expected 1"
        return 1
    }
}

check_import() {
    python3 -c "from xlite._C import Model; import xlite" || return 1
}

run_case() {
    local name="$1"
    local output status
    shift
    output=$("$@" 2>&1)
    status=$?
    if [ "$status" -eq 0 ]; then
        printf 'PASS: %s\n' "$name"
    else
        printf 'FAIL: %s\n' "$name"
        [ -z "$output" ] || printf '  %s\n' "$output"
        failures=$((failures + 1))
    fi
}

run_case "xlite shared libraries" check_xlite_libs
run_case "XLITE_SPARSE_MLA default" check_sparse_mla_default
run_case "xlite import" check_import

if [ "${failures}" -eq 0 ]; then
    printf 'ALL_TESTS_PASSED\n'
    exit 0
fi

printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
exit 1
