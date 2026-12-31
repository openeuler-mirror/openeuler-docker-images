#!/bin/bash
# KunpengTest: version-evidence=upstream
# KunpengTest functional test for the DLRM image.
#
# The DLRM source tree does not expose an independent application version
# string; the image version is verified by the pipeline against the pinned
# upstream commit. This script asserts real functional behaviour of the
# installed dependencies and the DLRM PyTorch training path.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_DIR="/opt/dlrm"
WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_source_tree() {
    if [[ ! -f "${APP_DIR}/dlrm_s_pytorch.py" || ! -f "${APP_DIR}/LICENSE" ]]; then
        printf 'FAIL: DLRM source tree is missing at %s\n' "${APP_DIR}"
        return 1
    fi
    printf 'PASS: DLRM source tree is present at %s\n' "${APP_DIR}"
    return 0
}

test_python_stack() {
    local out
    if out="$(python3 - <<'PY' 2>&1
import torch
import numpy
import sklearn
import onnx
import pydot
import tqdm
import future
import torchviz
import tensorboard
import mlperf_logging

assert torch.__version__, "torch version is empty"
print(
    "torch=%s numpy=%s sklearn=%s onnx=%s tensorboard=%s mlperf_logging=%s"
    % (
        torch.__version__,
        numpy.__version__,
        sklearn.__version__,
        onnx.__version__,
        tensorboard.__version__,
        mlperf_logging.__file__,
    )
)
PY
)"; then
        printf 'PASS: Python stack imports successfully (%s)\n' "${out}"
        return 0
    fi
    printf 'FAIL: Python stack import failed: %s\n' "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

test_dlrm_training() {
    local out rc
    if ! WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/dlrm-test.XXXXXX")"; then
        printf 'FAIL: could not create temporary directory\n'
        return 1
    fi
    out="$(cd "${WORKDIR}" && timeout 300 python3 "${APP_DIR}/dlrm_s_pytorch.py" \
        --mini-batch-size=2 --data-size=4 --nepochs=1 \
        --arch-interaction-op=dot --learning-rate=0.1 --debug-mode 2>&1)"
    rc=$?
    if [[ ${rc} -ne 0 ]]; then
        printf 'FAIL: DLRM training exited %s: %s\n' "${rc}" \
            "$(printf '%s' "${out}" | tail -n 5 | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -q 'Finished training it 1/2 of epoch 0'; then
        printf 'FAIL: DLRM training did not complete iteration 1/2\n'
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -q 'Finished training it 2/2 of epoch 0'; then
        printf 'FAIL: DLRM training did not complete iteration 2/2\n'
        return 1
    fi
    printf 'PASS: DLRM PyTorch training completed 2/2 iterations on CPU\n'
    return 0
}

main() {
    local failures=0
    test_source_tree    || failures=$((failures + 1))
    test_python_stack   || failures=$((failures + 1))
    test_dlrm_training  || failures=$((failures + 1))
    if [[ ${failures} -eq 0 ]]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
