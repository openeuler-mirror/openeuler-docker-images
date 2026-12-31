#!/bin/bash
# CPU-only functional test for the Vime Ascend NPU image (openEuler 24.03).
#
# Injected env vars: EXPECTED_VERSION (image version dir name, e.g.
# 0.4.0-a3 or 0.4.0-a5).

set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

EXPECTED_PKG_VERSION="${EXPECTED_VERSION%%-*}"

load_cann_env() {
    set +u
    if [ -f /usr/local/Ascend/ascend-toolkit/set_env.sh ]; then
        # shellcheck disable=SC1091
        source /usr/local/Ascend/ascend-toolkit/set_env.sh
    fi
    if [ -f /usr/local/Ascend/nnal/atb/set_env.sh ]; then
        # shellcheck disable=SC1091
        source /usr/local/Ascend/nnal/atb/set_env.sh
    fi
    set -u
}

test_vime_version() {
    local out rc
    if out="$(python3 - <<'PY' 2>&1
from importlib.metadata import PackageNotFoundError, version
try:
    print(version("vime"))
except PackageNotFoundError:
    raise SystemExit("vime distribution is not installed")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: vime version query exited %s: %s\n' "${rc}" "${out}"
        return 1
    fi

    if [ "${out}" != "${EXPECTED_PKG_VERSION}" ]; then
        printf 'FAIL: expected vime version <%s>, got <%s>\n' \
            "${EXPECTED_PKG_VERSION}" "${out}"
        return 1
    fi
    printf 'PASS: vime package version %s matches %s\n' "${out}" "${EXPECTED_VERSION}"
}

test_soc_version() {
    local expected_soc=""
    case "${EXPECTED_VERSION}" in
        *-a3) expected_soc="ascend910_9391" ;;
        *-a5) expected_soc="ascend950dt_9582" ;;
    esac
    if [ -n "${expected_soc}" ] && [ "${SOC_VERSION:-}" != "${expected_soc}" ]; then
        printf 'FAIL: expected SOC_VERSION=<%s>, got <%s>\n' \
            "${expected_soc}" "${SOC_VERSION:-<unset>}"
        return 1
    fi
    printf 'PASS: SOC_VERSION=%s\n' "${SOC_VERSION:-<unset>}"
}

test_data_and_ray() {
    local out rc
    if out="$(python3 -W ignore - <<'PY' 2>&1
import numpy, pyarrow, datasets, fastapi, starlette
from ray._private.serialization import SerializationContext
from ray._private.worker import global_worker
SerializationContext(global_worker)
print(f"numpy={numpy.__version__} pyarrow={pyarrow.__version__} datasets={datasets.__version__}")
PY
)"; then
        printf 'PASS: data stack and Ray SerializationContext OK (%s)\n' \
            "$(printf '%s' "${out}" | tail -n1)"
    else
        rc=$?
        printf 'FAIL: data/Ray check exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
}

test_core_imports() {
    local out rc
    if out="$(TORCH_DEVICE_BACKEND_AUTOLOAD=0 python3 -W ignore - <<'PY' 2>&1
import importlib, importlib.util

if importlib.util.find_spec("mindspeed") is not None:
    raise SystemExit("MindSpeed must be absent to avoid automatic MegatronAdaptor patches")

mods = [
    "torch", "torch_npu", "vllm", "vllm_ascend", "vime",
    "megatron", "megatron_adaptor", "transformer_engine",
    "torch_memory_saver", "sunabako", "vllm_router",
    "fla", "speculators", "nvidia_resiliency_ext", "modelopt", "ray",
]
for name in mods:
    importlib.import_module(name)
print(f"IMPORTS_OK={len(mods)}")
PY
)"; then
        printf 'PASS: mindspeed absent and all 16 core modules imported\n'
    else
        rc=$?
        printf 'FAIL: core import check exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
}

test_nvrx_async_checkpoint() {
    local out rc
    if out="$(TORCH_DEVICE_BACKEND_AUTOLOAD=0 python3 -W ignore - <<'PY' 2>&1
import inspect
import importlib.metadata as m
import megatron_adaptor  # noqa: F401
from megatron.core.dist_checkpointing.strategies.nvrx import has_nvrx_async_support
from nvidia_resiliency_ext.checkpointing.async_ckpt.cached_metadata_filesystem_reader import (
    CachedMetadataFileSystemReader,  # noqa: F401
)
from nvidia_resiliency_ext.checkpointing.async_ckpt.filesystem_async import (
    FileSystemWriterAsync,
)

assert m.version("nvidia-resiliency-ext") == "0.7.0"
assert has_nvrx_async_support()
assert "resolved_plan_data" in inspect.signature(FileSystemWriterAsync.preload_tensors).parameters
print("NVRX_OK")
PY
)"; then
        printf 'PASS: nvidia-resiliency-ext 0.7.0 async checkpoint support verified\n'
    else
        rc=$?
        printf 'FAIL: nvrx check exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
}

test_native_extensions_ldd() {
    local out rc
    if out="$(python3 - <<'PY' 2>&1
import pathlib, subprocess, sysconfig

sp = pathlib.Path(sysconfig.get_paths()["platlib"])
sos = sorted(
    p for p in sp.rglob("*.so")
    if any(k in str(p) for k in ("sunabako", "router", "torch_memory_saver"))
)
if not sos:
    raise SystemExit(f"no native extension .so found under {sp}")

missing = []
for so in sos:
    ldd_out = subprocess.check_output(["ldd", str(so)], text=True, stderr=subprocess.STDOUT)
    miss = [line.split()[0] for line in ldd_out.splitlines() if "not found" in line]
    if miss:
        missing.append(f"{so.relative_to(sp)}:{','.join(miss)}")

if missing:
    raise SystemExit("missing shared libraries: " + "; ".join(missing))

print("LDD_OK=" + ",".join(str(p.relative_to(sp)) for p in sos))
PY
)"; then
        printf 'PASS: native .so ldd check OK (%s)\n' "$(printf '%s' "${out}" | tail -n1)"
    else
        rc=$?
        printf 'FAIL: native .so ldd check exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
}

main() {
    local failures=0

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FATAL: python3 is required but not found in the image\n'
        return 1
    fi

    load_cann_env

    test_vime_version || failures=$((failures + 1))
    test_soc_version || failures=$((failures + 1))
    test_data_and_ray || failures=$((failures + 1))
    test_core_imports || failures=$((failures + 1))
    test_nvrx_async_checkpoint || failures=$((failures + 1))
    test_native_extensions_ldd || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
