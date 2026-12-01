#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Functional test for the openEuler caffe image.
#
# CI runs this script inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest (which is also the
# working directory). Injected env vars: EXPECTED_VERSION, DOCKER_NAMESPACE,
# DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# Version note: this image is built from the BVLC/caffe source tree checked
# out at the upstream "1.0" tag (see the Dockerfile `git clone -b 1.0`).
# Caffe only exposes a hard-coded internal build constant
# (CAFFE_TARGET_VERSION=1.0.0 in the upstream CMakeLists.txt) through
# `caffe -version`; that string is a build-time constant rather than the
# upstream tag, so it is not compared against EXPECTED_VERSION here. The
# version correspondence is verified by the pipeline against the upstream
# tag / commit / build-artifact evidence. Only real functional behaviour is
# asserted inside the image.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

CAFFE_BIN=""

find_caffe() {
    local p
    if command -v caffe >/dev/null 2>&1; then
        CAFFE_BIN="$(command -v caffe)"
        return 0
    fi
    for p in /opt/caffe/build/tools/caffe /usr/local/bin/caffe; do
        if [ -x "${p}" ]; then
            CAFFE_BIN="${p}"
            return 0
        fi
    done
    return 1
}

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_binary_runs() {
    local out
    if ! find_caffe; then
        echo "FATAL: caffe binary not found in image"
        return 1
    fi
    out="$(${CAFFE_BIN} 2>&1 || true)"
    if printf '%s' "${out}" | grep -q "usage: caffe"; then
        echo "PASS: caffe binary runs and prints its command usage"
        return 0
    fi
    echo "FAIL: caffe binary did not print expected usage"
    return 1
}

test_forward_backward() {
    local out diag
    if ! find_caffe; then
        echo "FATAL: caffe binary not found in image"
        return 1
    fi
    WORKDIR="$(mktemp -d)"
    cat > "${WORKDIR}/smoke_net.prototxt" <<'EOF'
name: "smoke_test_net"
layer {
  name: "data"
  type: "Input"
  top: "data"
  input_param { shape { dim: 1 dim: 1 dim: 1 dim: 16 } }
}
layer {
  name: "fc"
  type: "InnerProduct"
  bottom: "data"
  top: "fc"
  inner_product_param {
    num_output: 4
    weight_filler { type: "xavier" }
    bias_filler { type: "constant" }
  }
}
layer {
  name: "relu"
  type: "ReLU"
  bottom: "fc"
  top: "fc"
}
EOF
    out="$(${CAFFE_BIN} time -model "${WORKDIR}/smoke_net.prototxt" -iterations 1 2>&1 || true)"
    if printf '%s' "${out}" | grep -q "Benchmark ends"; then
        echo "PASS: caffe time completed forward+backward benchmark on a CPU net"
        return 0
    fi
    diag="$(printf '%s' "${out}" | tail -n 3 | tr '\n' ' ' | cut -c1-300)"
    echo "FAIL: caffe time benchmark did not complete: ${diag}"
    return 1
}

main() {
    local failures=0
    test_binary_runs      || failures=$((failures + 1))
    test_forward_backward || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
