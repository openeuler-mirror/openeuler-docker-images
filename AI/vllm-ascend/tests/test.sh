#!/bin/bash
# KunpengTest functional test for the vLLM Ascend NPU platform plugin image.
#
# CI runs this script inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# The image tag is "<vllm-ascend version>-<torch_npu>-<cann>-..." (documented
# in AI/vllm-ascend/README.md), so the leading component of EXPECTED_VERSION is
# the installed vllm_ascend package version and the torch_npu<ver> component is
# the installed torch-npu version.
#
# No NPU hardware/driver is mounted in the CI test container. Tests therefore
# stay on the CPU-only side of the stack: package metadata, vLLM plugin entry
# point loading, importing the real NPUPlatform class, verifying the compiled
# custom-kernel extensions load and register their ops, the built AclNN custom
# op shared libraries, the torch-npu/torch backend metadata, and dependency
# version constraints declared by the installed vllm_ascend distribution.

set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

EXPECTED_PKG_VERSION="${EXPECTED_VERSION%%-*}"
EXPECTED_TORCH_NPU_VERSION=""
if [[ "${EXPECTED_VERSION}" =~ torch_npu([^-]+) ]]; then
    EXPECTED_TORCH_NPU_VERSION="${BASH_REMATCH[1]}"
fi
VLLM_ASCEND_SRC="/vllm-workspace/vllm-ascend"
WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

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

test_package_version() {
    local out rc
    if out="$(python3 - <<'PY' 2>&1
from importlib.metadata import PackageNotFoundError, version

try:
    print(version("vllm_ascend"))
except PackageNotFoundError:
    raise SystemExit("vllm_ascend distribution is not installed")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: vllm_ascend version query exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi

    if [ "${out}" != "${EXPECTED_PKG_VERSION}" ]; then
        printf 'FAIL: expected vllm_ascend package version <%s>, got <%s>\n' \
            "${EXPECTED_PKG_VERSION}" \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi

    printf 'PASS: vllm_ascend package version %s matches image %s\n' \
        "${out}" "${EXPECTED_VERSION}"
    return 0
}

test_platform_plugin_entrypoint() {
    local out rc
    if out="$(TORCH_DEVICE_BACKEND_AUTOLOAD=0 HOME="${WORKDIR}" python3 - <<'PY' 2>&1
from importlib.metadata import distribution

entry_points = distribution("vllm_ascend").entry_points
matches = [
    ep for ep in entry_points
    if ep.group == "vllm.platform_plugins" and ep.name == "ascend"
]
if len(matches) != 1:
    present = [
        f"{ep.group}:{ep.name}={ep.value}"
        for ep in entry_points
        if ep.group == "vllm.platform_plugins"
    ]
    raise SystemExit(
        "expected exactly one ascend vllm.platform_plugins entry point, got: "
        + ",".join(present)
    )
ep = matches[0]
if ep.value != "vllm_ascend:register":
    raise SystemExit(f"unexpected platform plugin entry point value: {ep.value!r}")
register = ep.load()
if not callable(register):
    raise SystemExit(f"entry point did not resolve to a callable: {register!r}")
target = register()
if target != "vllm_ascend.platform.NPUPlatform":
    raise SystemExit(f"register() returned unexpected target: {target!r}")
print(f"ENTRYPOINT_OK {ep.name}={ep.value} target={target}")
PY
)"; then
        printf 'PASS: vllm.platform_plugins entry point loads and resolves target\n'
        return 0
    else
        rc=$?
        printf 'FAIL: vllm.platform_plugins entry point check exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
}

test_register_npu_platform() {
    local out rc
    if out="$(TORCH_DEVICE_BACKEND_AUTOLOAD=0 HOME="${WORKDIR}" python3 - <<'PY' 2>&1
import importlib

import vllm_ascend
from vllm.platforms import Platform

target = vllm_ascend.register()
if target != "vllm_ascend.platform.NPUPlatform":
    raise SystemExit(f"unexpected register() target: {target!r}")
if "." not in target:
    raise SystemExit(f"register() target is not a qualified class name: {target!r}")

module_name, class_name = target.rsplit(".", 1)
module = importlib.import_module(module_name)
platform_cls = getattr(module, class_name, None)
if platform_cls is None:
    raise SystemExit(f"{target} not found in module {module_name}")
if not isinstance(platform_cls, type) or not issubclass(platform_cls, Platform):
    raise SystemExit(
        f"{target} is not a vllm.platforms.Platform subclass: {platform_cls!r}"
    )

from vllm_ascend.platform import NPUPlatform

if NPUPlatform is not platform_cls:
    raise SystemExit("imported vllm_ascend.platform.NPUPlatform differs from register() target")
if NPUPlatform.device_type != "npu" or NPUPlatform.device_name != "npu":
    raise SystemExit(
        "unexpected NPUPlatform identity: "
        f"device_type={NPUPlatform.device_type!r} "
        f"device_name={NPUPlatform.device_name!r}"
    )
print(
    f"PLATFORM_OK {module_name}.{class_name} "
    f"device_type={NPUPlatform.device_type} enum={NPUPlatform._enum.name}"
)
PY
)"; then
        printf 'PASS: NPUPlatform class imported and is a vLLM Platform subclass\n'
        return 0
    else
        rc=$?
        printf 'FAIL: NPUPlatform import/contract check exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
}

test_native_extensions() {
    local ext_dir="${VLLM_ASCEND_SRC}/vllm_ascend"
    local out rc
    if out="$(python3 - "${ext_dir}" <<'PY' 2>&1
import glob
import os
import sys

ext_dir = sys.argv[1]
problems = []
checked = []
for pattern in ("vllm_ascend_C*.so", "libvllm_ascend_kernels.so"):
    matches = sorted(glob.glob(os.path.join(ext_dir, pattern)))
    if not matches:
        problems.append(f"missing {pattern} under {ext_dir}")
        continue
    for path in matches:
        if not os.path.isfile(path):
            problems.append(f"not a regular file: {path}")
            continue
        if os.path.getsize(path) == 0:
            problems.append(f"empty artifact: {path}")
            continue
        with open(path, "rb") as fh:
            magic = fh.read(4)
        if magic != b"\x7fELF":
            problems.append(f"not an ELF shared object: {path}")
            continue
        checked.append(os.path.basename(path))
if problems:
    print("PROBLEMS=" + " | ".join(problems))
    raise SystemExit(1)
print("ARTIFACTS=" + ",".join(checked))
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: native extension artifact check exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi

    if out="$(TORCH_DEVICE_BACKEND_AUTOLOAD=0 HOME="${WORKDIR}" python3 - <<'PY' 2>&1
import torch
import torch_npu  # noqa: F401
import vllm_ascend.vllm_ascend_C as native_ext

op = getattr(getattr(torch.ops, "_C_ascend", None), "get_physical_device_id", None)
if op is None:
    raise SystemExit(
        "get_physical_device_id was not registered in torch.ops._C_ascend"
    )
print(f"EXTENSION_LOADED={native_ext.__file__}")
PY
)"; then
        printf 'PASS: compiled vllm_ascend_C and kernels extension load and register ops\n'
        return 0
    else
        rc=$?
        printf 'FAIL: loading vllm_ascend.vllm_ascend_C exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
}

test_aclnn_custom_ops_installed() {
    local ops_dir="${VLLM_ASCEND_SRC}/vllm_ascend/_cann_ops_custom"
    local out rc
    if out="$(python3 - "${ops_dir}" <<'PY' 2>&1
import os
import sys

ops_dir = sys.argv[1]
shared_libs = []
if os.path.isdir(ops_dir):
    for root, _dirs, files in os.walk(ops_dir):
        for name in files:
            if not name.endswith(".so"):
                continue
            path = os.path.join(root, name)
            if os.path.getsize(path) <= 0:
                continue
            with open(path, "rb") as fh:
                if fh.read(4) != b"\x7fELF":
                    continue
            shared_libs.append(path)
if not shared_libs:
    print(
        "PROBLEMS=no non-empty ELF shared library found under "
        + ops_dir
    )
    raise SystemExit(1)
print(
    "ACLNN_LIBS="
    + ",".join(os.path.relpath(p, ops_dir) for p in sorted(shared_libs)[:10])
)
PY
)"; then
        printf 'PASS: built AclNN custom ops installed under _cann_ops_custom (%s)\n' \
            "$(printf '%s' "${out}" | cut -c1-250)"
        return 0
    else
        rc=$?
        printf 'FAIL: built AclNN custom ops check exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
}

test_torch_npu_backend() {
    local out rc
    if out="$(python3 - "${EXPECTED_TORCH_NPU_VERSION}" <<'PY' 2>&1
import sys
from importlib.metadata import PackageNotFoundError, distribution, version

from packaging.requirements import Requirement

expected_npu = sys.argv[1]
problems = []
try:
    actual_npu = version("torch-npu")
except PackageNotFoundError:
    actual_npu = "<missing>"
    problems.append("torch-npu distribution is missing")
if expected_npu:
    if actual_npu != expected_npu:
        problems.append(
            f"torch-npu version mismatch: expected=<{expected_npu}> actual=<{actual_npu}>"
        )
else:
    try:
        requires = distribution("vllm_ascend").requires or []
    except PackageNotFoundError:
        requires = []
    for raw in requires:
        req = Requirement(raw)
        if req.name.lower() != "torch-npu":
            continue
        if req.marker is not None and not req.marker.evaluate():
            continue
        if actual_npu != "<missing>" and not req.specifier.contains(
            actual_npu, prereleases=True
        ):
            problems.append(f"torch-npu=={actual_npu} violates {raw}")
        break
try:
    actual_torch = version("torch")
except PackageNotFoundError:
    actual_torch = "<missing>"
    problems.append("torch distribution is missing")
print(f"TORCH={actual_torch}")
print(f"TORCH_NPU={actual_npu}")
if problems:
    print("PROBLEMS=" + " | ".join(problems))
    raise SystemExit(1)
print("TORCH_BACKEND_OK")
PY
)"; then
        printf 'PASS: torch-npu matches expected (%s) and torch metadata is installed\n' \
            "${EXPECTED_TORCH_NPU_VERSION:-vllm_ascend metadata}"
        return 0
    else
        rc=$?
        printf 'FAIL: torch-npu/torch backend check exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
}

test_runtime_dependencies() {
    local out rc
    if out="$(python3 - <<'PY' 2>&1
from importlib.metadata import PackageNotFoundError, distribution, version

from packaging.requirements import Requirement

requires = distribution("vllm_ascend").requires or []
problems = []
checked = 0
for raw in requires:
    req = Requirement(raw)
    if req.marker is not None and not req.marker.evaluate():
        continue
    try:
        actual = version(req.name)
    except PackageNotFoundError:
        problems.append(f"missing {req.name} (required by {raw})")
        continue
    if not req.specifier.contains(actual, prereleases=True):
        problems.append(f"{req.name}=={actual} violates {raw}")
        continue
    checked += 1
if not requires:
    problems.append("vllm_ascend distribution exposes no Requires-Dist metadata")
for extra_name in ("vllm",):
    try:
        extra_version = version(extra_name)
    except PackageNotFoundError:
        problems.append(f"missing {extra_name} distribution")
        continue
    if not extra_version or extra_version == "0.0.0":
        problems.append(f"{extra_name} has unusable version metadata: {extra_version!r}")
    print(f"{extra_name.upper()}={extra_version}")
print(f"CHECKED_REQUIREMENTS={checked}")
if problems:
    print("PROBLEMS=" + " | ".join(problems))
    raise SystemExit(1)
print("RUNTIME_DEPS_OK")
PY
)"; then
        printf 'PASS: all vllm_ascend dependency requirements are installed and version-compatible\n'
        return 0
    else
        rc=$?
        printf 'FAIL: runtime dependency check exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-400)"
        return 1
    fi
}

main() {
    local failures=0

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FATAL: python3 is required but not found in the image\n'
        return 1
    fi

    WORKDIR="$(mktemp -d)" || {
        printf 'FATAL: mktemp failed\n'
        return 1
    }

    load_cann_env

    cat > "${WORKDIR}/sitecustomize.py" <<'PY'
import ctypes
import glob
import os


def _seed_soc_version():
    try:
        acl = ctypes.CDLL("libascendcl.so")
        acl.aclrtGetSocName.restype = ctypes.c_char_p
        if acl.aclrtGetSocName():
            return
        rt = ctypes.CDLL("libruntime.so")
        rt.rtSetSocVersion.argtypes = [ctypes.c_char_p]
        rt.rtSetSocVersion.restype = ctypes.c_int
    except OSError:
        return

    soc = os.environ.get("SOC_VERSION", "")
    if not soc:
        return
    candidates = []
    home = os.environ.get("ASCEND_HOME_PATH") or os.environ.get("ASCEND_TOOLKIT_HOME") or ""
    for pattern in (
        os.path.join(home, "data", "platform_config", "*.ini"),
        os.path.join(home, "*", "data", "platform_config", "*.ini"),
    ):
        for path in glob.glob(pattern):
            name = os.path.splitext(os.path.basename(path))[0]
            if name.lower() == soc.lower():
                candidates.append(name)
    candidates.append(soc[:1].upper() + soc[1:])
    for name in candidates:
        if rt.rtSetSocVersion(name.encode()) == 0:
            return


_seed_soc_version()
PY
    export PYTHONPATH="${WORKDIR}${PYTHONPATH:+:${PYTHONPATH}}"

    test_package_version || failures=$((failures + 1))
    test_platform_plugin_entrypoint || failures=$((failures + 1))
    test_register_npu_platform || failures=$((failures + 1))
    test_native_extensions || failures=$((failures + 1))
    test_aclnn_custom_ops_installed || failures=$((failures + 1))
    test_torch_npu_backend || failures=$((failures + 1))
    test_runtime_dependencies || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
