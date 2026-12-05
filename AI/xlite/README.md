# Quick reference

- The official xlite Ascend docker images

- Maintained by: [openEuler CloudNative SIG](https://gitee.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://gitee.com/openeuler/cloudnative), [openEuler](https://gitee.com/openeuler/community)

# xlite | openEuler

Current xlite docker images are built on the [openEuler](https://repo.openeuler.org/) distribution. This repository is free to use and exempted from per-user rate limits.

[xlite](https://atomgit.com/openeuler/GVirt) is the lightweight inference runtime frontend of GVirt. It provides a C++ model graph plus AscendC/CCE kernels for Ascend NPUs, and integrates with vLLM-Ascend through `xlite_graph_config`. By moving the model execution path out of Python and running independent kernels on parallel streams, xlite reduces host overhead and improves utilization for large-model prefill and decode.

This image is built for **Atlas A2 / Ascend 910B** and ships the exact software stack used by the validated GLM-5.3-Flash xlite benchmark:

| Component | Version / revision |
|---|---|
| xlite | `0.2.0rc7` — GVirt `test` @ `f67cfb917a713f56e5c56984857a931c7a110164` |
| vLLM | `0.34.0` @ `62d4bc3c7e33b1b6c906e233e6af2d3506c482ca` |
| vLLM-Ascend | `0.34.0` @ `6b4d41666331194e442dc12344cdc7f335a4b4dd` |
| CANN | `9.2.1` |
| torch / torch_npu | `2.10.0` / `2.10.0.post7` |
| Python | `3.12` |
| OS | openEuler 24.03-LTS-SP4 (`aarch64`) |

`XLITE_SPARSE_MLA=1` is set by default in the image. With this switch, GLM-5 hybrid-KDA sparse-MLA layers use the xlite `XliteOpSparseMLA` kernel for both prefill and decode. Unset it only when you explicitly want the `flash_mla_v2` path.

# Supported tags and respective Dockerfile links

The tag consists of the xlite version, the vLLM-Ascend version, and the software-stack versions. The details are as follows:

| Tags | Currently | Architectures |
|--|--|--|
|[0.2.0rc7-gf67cfb9-vllm_ascend0.34.0-torch_npu2.10.0.post7-cann9.2.1-python3.12-oe2403sp4](https://atomgit.com/openeuler/openeuler-docker-images/blob/master/AI/xlite/0.2.0rc7-gf67cfb9-vllm_ascend0.34.0-torch_npu2.10.0.post7-cann9.2.1-python3.12/24.03-lts-sp4/Dockerfile)| xlite 0.2.0rc7 (GVirt test `f67cfb9`) with vLLM 0.34.0 + vLLM-Ascend 0.34.0, torch_npu 2.10.0.post7, CANN 9.2.1 on openEuler 24.03-LTS-SP4 | arm64 |

# Usage

## Quick start 1: supported devices

- Atlas A2 Training series (Atlas 800T A2, Atlas 900 A2 PoD, Atlas 200T A2 Box16, Atlas 300T A2)
- Atlas 800I A2 Inference series (Atlas 800I A2)

This image is compiled for the Ascend 910B device family and is **not** intended for A3 (`910C`) or A5. A2 servers are `aarch64`; the image is published for `arm64` only.

Before starting the container, confirm that the host has the Ascend driver and firmware installed:

```bash
npu-smi info
ls /dev/davinci* /dev/davinci_manager /dev/devmm_svm /dev/hisi_hdc
```

## Quick start 2: run the container

```bash
export DEVICE=/dev/davinci0
export IMAGE=openeuler/xlite:0.2.0rc7-gf67cfb9-vllm_ascend0.34.0-torch_npu2.10.0.post7-cann9.2.1-python3.12-oe2403sp4

docker run --rm \
  --name xlite \
  --device $DEVICE \
  --device /dev/davinci_manager \
  --device /dev/devmm_svm \
  --device /dev/hisi_hdc \
  -v /usr/local/dcmi:/usr/local/dcmi \
  -v /usr/local/bin/npu-smi:/usr/local/bin/npu-smi \
  -v /usr/local/Ascend/driver/lib64/:/usr/local/Ascend/driver/lib64/ \
  -v /usr/local/Ascend/driver/version.info:/usr/local/Ascend/driver/version.info \
  -v /etc/ascend_install.info:/etc/ascend_install.info \
  -p 8000:8000 \
  -it $IMAGE bash
```

Inside the container, verify the stack:

```bash
python3 -c "import torch, torch_npu, vllm, vllm_ascend, xlite; print('xlite', xlite.__version__); print('npu available:', torch.npu.is_available())"
python3 -c "import os; print('XLITE_SPARSE_MLA =', os.environ.get('XLITE_SPARSE_MLA'))"
```

`XLITE_SPARSE_MLA` should report `1`.

## Quick start 3: serve GLM-5.3-Flash with xlite

The benchmark configuration uses 8 cards, `tensor-parallel-size 8`, expert parallelism, and xlite full mode. Adjust the model path and device visibility for your environment.

```bash
export MODEL_PATH=/path/to/GLM-5.3-Flash-w8a8
export ASCEND_RT_VISIBLE_DEVICES=0,1,2,3,4,5,6,7

export PYTORCH_NPU_ALLOC_CONF=expandable_segments:True,pin_memory_expandable_segments:True
export HCCL_OP_EXPANSION_MODE=AIV
export VLLM_EXECUTE_MODEL_TIMEOUT_SECONDS=30000
export HCCL_EXEC_TIMEOUT=3600
export HCCL_CONNECT_TIMEOUT=1200

vllm serve "$MODEL_PATH" \
  --host 0.0.0.0 \
  --port 8000 \
  --served-model-name glm \
  --data-parallel-size 1 \
  --tensor-parallel-size 8 \
  --enable-expert-parallel \
  --seed 1024 \
  --quantization ascend \
  --trust-remote-code \
  --max-model-len 81920 \
  --max-num-seqs 64 \
  --max-num-batched-tokens 8192 \
  --gpu-memory-utilization 0.92 \
  --kv-cache-dtype bfloat16 \
  --block-size 128 \
  --enable-chunked-prefill \
  --async-scheduling \
  --disable-prefix-caching \
  --additional-config '{"xlite_graph_config":{"enabled":true,"full_mode":true}}' \
  --api-server-count 1
```

Notes:

- Do not add `--speculative-config` for MTP. The validated benchmark stack does not enable MTP.
- `--additional-config '{"xlite_graph_config":{"enabled":true,"full_mode":true}}'` is what turns on xlite model execution; the image does not enable it implicitly.
- The image sets `XLITE_SPARSE_MLA=1`. Setting it to `0` routes GLM-5 sparse MLA to `flash_mla_v2` instead.
- For short-context or non-GLM-5 models, start without `xlite_graph_config` first, then enable xlite once the model runs natively.

## Quick start 4: smoke test the image

The repository test script checks the pinned versions, the xlite shared libraries, and the default `XLITE_SPARSE_MLA` value:

```bash
docker run --rm --entrypoint bash \
  -v "$PWD/AI/xlite/tests:/tmp/eptest:ro" \
  $IMAGE /tmp/eptest/test.sh
```

If the harness is not mounted, run the equivalent checks directly:

```bash
python3 - <<'PY'
import os, pathlib
import torch, torch_npu, vllm, vllm_ascend, xlite

print("xlite       ", xlite.__version__)
print("vllm        ", vllm.__version__)
print("vllm-ascend ", vllm_ascend.__version__)
print("torch       ", torch.__version__)
print("torch_npu   ", torch_npu.__version__)
print("XLITE_SPARSE_MLA", os.environ.get("XLITE_SPARSE_MLA"))
print("xlite libs  ", sorted(p.name for p in (pathlib.Path(xlite.__file__).parent / "lib").glob("*.so")))
PY
```

# Build

The Dockerfile installs every source dependency from the personal mirror branches and verifies the resolved commit:

| Source | Repository | Ref | Commit |
|---|---|---|---|
| vLLM | `https://github.com/dengtianmin/vllm.git` | `test` | `62d4bc3c7e33b1b6c906e233e6af2d3506c482ca` |
| vLLM-Ascend | `https://github.com/dengtianmin/vllm-ascend.git` | `test` | `6b4d41666331194e442dc12344cdc7f335a4b4dd` |
| xlite | `https://atomgit.com/qq_43570675/GVirt.git` | `test` | `f67cfb917a713f56e5c56984857a931c7a110164` |

If a mirror branch advances, the build fails at the commit assertion instead of silently producing a different stack. To rebuild with a new revision, update the corresponding `*_COMMIT` build argument (and the matching ref if needed):

```bash
docker buildx build \
  --platform linux/arm64 \
  --build-arg VLLM_COMMIT=<new-commit> \
  --build-arg VLLM_ASCEND_COMMIT=<new-commit> \
  --build-arg XLITE_COMMIT=<new-commit> \
  -t openeuler/xlite:<tag> .
```

The build compiles the vLLM Rust frontend, vLLM-Ascend custom Ascend kernels, and the xlite AscendC kernels. Use `--build-arg MAX_JOBS=<n>` and `--build-arg CARGO_BUILD_JOBS=<n>` to bound parallelism on shared builders.

# Question and answering

- Report issues and ask questions in the [openEuler CloudNative SIG](https://gitee.com/openeuler/cloudnative) repository.
- xlite upstream: <https://atomgit.com/openeuler/GVirt>
- vLLM-Ascend documentation: <https://docs.vllm.ai/projects/ascend/>
