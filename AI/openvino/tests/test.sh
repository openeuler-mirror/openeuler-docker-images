#!/bin/bash

PYTHON="python3"

require_python() {
    if ! command -v "${PYTHON}" >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in PATH\n' >&2
        return 1
    fi
    printf 'PASS: python3 available at %s\n' "$(command -v "${PYTHON}")"
}

test_version() {
    local output rc

    if output="$("${PYTHON}" - 2>&1 <<'PY'
import importlib.metadata

import openvino as ov

distribution_version = importlib.metadata.version("openvino")
runtime_version = ov.__version__
if runtime_version != distribution_version and not runtime_version.startswith(
    distribution_version + "-"
):
    raise SystemExit(
        f"openvino.__version__ {runtime_version!r} does not match "
        f"distribution version {distribution_version!r}"
    )
print(distribution_version)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: openvino version lookup exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: openvino version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact openvino version: %s\n' "${output}"
}

test_cpu_inference() {
    local output rc

    if output="$("${PYTHON}" - 2>&1 <<'PY'
import numpy as np
import openvino as ov

input_shape = ov.Shape([1, 4])
param_node = ov.opset13.parameter(input_shape, ov.Type.f32, name="data")
bias_node = ov.op.Constant(ov.Type.f32, input_shape, [10.0, 20.0, 30.0, 40.0])
add_node = ov.opset13.add(param_node, bias_node)
model = ov.Model(add_node, [param_node], "add_model")

core = ov.Core()
available = list(core.available_devices)
if "CPU" not in available:
    raise SystemExit(f"CPU device not available: {available}")

compiled_model = core.compile_model(model, "CPU")
input_data = np.array([[1.0, 2.0, 3.0, 4.0]], dtype=np.float32)
results = compiled_model.infer_new_request({0: input_data})
output = np.asarray(next(iter(results.values())))
expected = np.array([[11.0, 22.0, 33.0, 44.0]], dtype=np.float32)

if output.shape != expected.shape:
    raise SystemExit(
        f"output shape mismatch: expected={expected.shape} actual={output.shape}"
    )
if not np.allclose(output, expected, rtol=0.0, atol=1e-5):
    raise SystemExit(
        f"output value mismatch: expected={expected.tolist()} actual={output.tolist()}"
    )

print(f"PASS: CPU inference add model output={output.tolist()}")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: CPU inference exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    printf '%s\n' "${output}"
}

main() {
    local failures=0

    if [[ -z "${EXPECTED_VERSION:-}" ]]; then
        printf 'FAIL: EXPECTED_VERSION is required\n' >&2
        return 1
    fi

    if ! require_python; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_cpu_inference; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
