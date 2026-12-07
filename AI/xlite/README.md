# xlite | openEuler Container Images

## Maintenance

- Official openEuler xlite Ascend container images

- Maintained by: [openEuler SIG-Intelligence](https://www.openeuler.org/zh/sig/sig-intelligence)

- Get help: [openEuler SIG-Intelligence](https://www.openeuler.org/zh/sig/sig-intelligence) (mailing list intelligence@openeuler.org), [openEuler community](https://atomgit.com/openeuler/community)

## Overview

![xlite logo](images/logo.png)

The current xlite container images are built on the [openEuler](https://repo.openeuler.org/) distribution. This repository is free to use and is not subject to per-user rate limits.

[xlite](https://atomgit.com/openeuler/GVirt) is the lightweight inference runtime frontend of GVirt. It provides C++ model graphs and AscendC/CCE operators for Ascend NPUs, and integrates with vLLM-Ascend via `xlite_graph_config`. xlite moves the model execution path out of Python and runs independent operators on parallel streams, reducing host-side overhead and improving utilization during both the prefill and decode phases of large language models.

This image is built for **Atlas A2 / Ascend 910B** and ships the complete software stack used by the validated GLM-5.3-Flash xlite benchmark:

| Component | Version / Revision |
|---|---|
| xlite | `0.2.0rc7` — GVirt `test` branch @ `f67cfb917a713f56e5c56984857a931c7a110164` |
| vLLM | `0.34.0` @ `62d4bc3c7e33b1b6c906e233e6af2d3506c482ca` |
| vLLM-Ascend | `0.34.0` @ `6b4d41666331194e442dc12344cdc7f335a4b4dd` |
| CANN | `9.2.1` |
| torch / torch_npu | `2.10.0` / `2.10.0.post7` |
| Python | `3.12` |
| OS | openEuler 24.03-LTS-SP4 (`aarch64`) |

The image sets `XLITE_SPARSE_MLA=1` by default. With this flag enabled, the GLM-5 hybrid KDA sparse MLA layers use xlite's `XliteOpSparseMLA` operator in both the prefill and decode phases. Only unset it if you explicitly want the `flash_mla_v2` path.

## Supported Tags and Dockerfile Links

Tags are composed of the xlite version, the vLLM-Ascend version, and the software stack versions, as detailed below:

| Tag | Current Status | Architecture |
|--|--|--|
|[0.2.0rc7-gf67cfb9-vllm_ascend0.34.0-torch_npu2.10.0.post7-cann9.2.1-python3.12-oe2403sp4](https://atomgit.com/openeuler/openeuler-docker-images/blob/master/AI/xlite/0.2.0rc7-gf67cfb9-vllm_ascend0.34.0-torch_npu2.10.0.post7-cann9.2.1-python3.12/24.03-lts-sp4/Dockerfile)| xlite 0.2.0rc7 (GVirt `test` branch `f67cfb9`) with vLLM 0.34.0 + vLLM-Ascend 0.34.0, torch_npu 2.10.0.post7, CANN 9.2.1, built on openEuler 24.03-LTS-SP4 | arm64 |

## Usage

### Quick Start 1: Supported Devices

- Atlas A2 training series (Atlas 800T A2, Atlas 900 A2 PoD, Atlas 200T A2 Box16, Atlas 300T A2)
- Atlas 800I A2 inference series (Atlas 800I A2)

This image is compiled for Ascend 910B series devices and is **not** suitable for A3 (`910C`) or A5. A2 servers are `aarch64`, so the image is published only for `arm64`.

Before starting a container, make sure the Ascend driver and firmware are installed on the host:

```bash
npu-smi info
ls /dev/davinci* /dev/davinci_manager /dev/devmm_svm /dev/hisi_hdc
```

### Quick Start 2: Running the Container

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
  --entrypoint bash -it $IMAGE
```

Verify the software stack inside the container:

```bash
python3 -c "import torch, torch_npu, vllm, vllm_ascend, xlite; print('xlite', xlite.__version__); print('npu available:', torch.npu.is_available())"
python3 -c "import os; print('XLITE_SPARSE_MLA =', os.environ.get('XLITE_SPARSE_MLA'))"
```

`XLITE_SPARSE_MLA` should print `1`.

### Quick Start 3: Deploying GLM-5.3-Flash with xlite and Core Isolation

The image entrypoint is `/workdir/msboost/start.sh` with a default command of `up`. Running `docker run` directly (with the same mounts as Quick Start 2) executes the complete validated workflow:

1. Start `vllm serve` in the background — TP8/DP1/EP8, xlite full mode, `--enforce-eager`, speculative decoding disabled;
2. Poll `/health` until the service is ready;
3. Apply msboost core isolation via `affinity_sched` and print the final CPU affinity.

```bash
docker run -d --name xlite \
  --device /dev/davinci0 ... \
  -v /usr/local/Ascend/driver/lib64/:/usr/local/Ascend/driver/lib64/ \
  -v /data1/models:/data1/models:ro \
  -p 8000:8000 \
  $IMAGE
```

Subcommands — append them after `docker run ... $IMAGE`:

| Command | Action |
|---|---|
| `up` (default) | Start vLLM, wait for the health check to pass, apply core isolation |
| `dry-run` | Only print the affinity scheduling result without applying it |
| `status` | Print the current affinity of matching processes |
| `verify` | Run `taskset -pc` on every `VLLM::` process |
| `restore` | Restore process/thread affinity, irqbalance, and `kernel.numa_balancing` |

Overridable via environment variables: `MODEL_PATH`, `PORT`, `TP_SIZE`, `HEALTH_TIMEOUT`, `RESULT_DIR`, `RUN_ID`, `ASCEND_RT_VISIBLE_DEVICES`. The exact `vllm serve` launch arguments live in `/workdir/msboost/start.sh` inside the image.

The deployment is pinned to 8 cards by default: the startup script exports `ASCEND_RT_VISIBLE_DEVICES=0,1,2,3,4,5,6,7` and runs `--tensor-parallel-size 8`, so the image assumes a full 8-NPU A2 server. On smaller nodes, override both `ASCEND_RT_VISIBLE_DEVICES` and `TP_SIZE` (e.g. `2`); the msboost affinity scheduling plan is still hardcoded for the TP8 process layout and is skipped automatically when `TP_SIZE != 8`.

Expected CPU affinity after running `up` on a 192-core A2 server:

| Process | CPUs |
|---|---|
| `VLLM::EngineCore` + `Worker_TP0/TP1` | 0-23 |
| `Worker_TP2/TP3` | 24-47 |
| `Worker_TP4/TP5` | 48-71 |
| `Worker_TP6/TP7` | 72-95 |
| Background processes | 96-191 |

After scheduling, vLLM's memory pages are migrated to the target NUMA nodes (`migratepages`) and `kernel.numa_balancing` is disabled; the kernel keeps the affinity after the script exits. Service logs and process IDs are stored in `/workspace/bench_results/<RUN_ID>/`.

Notes:

- Do not add `--speculative-config` for MTP. The validated benchmark stack runs without MTP.
- `--additional-config '{"xlite_graph_config":{"enabled":true,"full_mode":true}}'` enables xlite model execution; the image does not enable this configuration implicitly.
- The image sets `XLITE_SPARSE_MLA=1`. Setting it to `0` routes GLM-5 sparse MLA layers through the `flash_mla_v2` path instead.
- For short contexts or non-GLM-5 models, it is recommended to start without `xlite_graph_config` first, confirm the model runs natively, and then enable xlite.

## Questions and Answers

- Please report issues and ask questions in the [openEuler SIG-Intelligence](https://www.openeuler.org/zh/sig/sig-intelligence) community (mailing list intelligence@openeuler.org).
- xlite upstream repository: <https://atomgit.com/openeuler/GVirt>
- vLLM-Ascend documentation: <https://docs.vllm.ai/projects/ascend/>
