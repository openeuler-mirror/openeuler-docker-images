#!/bin/bash
# Functional smoke test for the xlite image.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# Each case prints exactly one PASS/FAIL/SKIP line.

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
    # torch 2.10 autoloads registered device backends on `import torch`, which
    # imports torch_npu and requires the host Ascend driver (libascend_hal.so).
    # Disabling autoload keeps `import torch` driver-independent.
    TORCH_DEVICE_BACKEND_AUTOLOAD=0 python3 -c "from xlite._C import Model; import xlite" || return 1
}

# The host Ascend driver is volume-mounted at runtime, never baked into the
# image. Without it torch_npu (and therefore a plain `import torch`) cannot be
# imported, so the import case is skipped on driver-less hosts such as CI.
have_ascend_driver() {
    ldconfig -p 2>/dev/null | grep -q 'libascend_hal\.so' && return 0
    find /usr/local/Ascend/driver -name libascend_hal.so -print -quit 2>/dev/null | grep -q .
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

run_skip() {
    printf 'SKIP: %s (%s)\n' "$1" "$2"
}

run_case "xlite shared libraries" check_xlite_libs
run_case "XLITE_SPARSE_MLA default" check_sparse_mla_default
if have_ascend_driver; then
    run_case "xlite import" check_import
else
    run_skip "xlite import" "no Ascend driver mounted; torch_npu import requires libascend_hal.so"
fi

if [ "${failures}" -eq 0 ]; then
    printf 'ALL_TESTS_PASSED\n'
    exit 0
fi

printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
exit 1
