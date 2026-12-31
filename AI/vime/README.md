# Quick reference

- The official Vime (Ascend NPU) docker images

- Maintained by: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative), [openEuler](https://atomgit.com/openeuler/community)

# Vime | openEuler

Current Vime docker images are built on the [openEuler](https://repo.openeuler.org/) and `vllm-ascend` (CANN 9.2.1, Python 3.12). This repository is free to use and exempted from per-user rate limits.

[Vime](https://github.com/vllm-project/vime) is an RL post-training framework from the vLLM community that pairs Megatron training with vLLM rollout and native HCCL weight synchronization on Ascend NPUs.

# Supported tags and respective Dockerfile links

The tag of each Vime docker image consists of the version of Vime, target chip, and the version of basic image. The details are as follows:

| Tags | Currently | Architectures |
|--|--|--|
|[0.4.0-a3-oe2403sp4](https://atomgit.com/openeuler/openeuler-docker-images/blob/master/AI/vime/0.4.0-a3/24.03-lts-sp4/Dockerfile)| Vime 0.4.0 for Atlas A3 (`ascend910_9391`), CANN 9.2.1, openEuler 24.03-LTS-SP4 | arm64 |
|[0.4.0-a5-oe2403sp4](https://atomgit.com/openeuler/openeuler-docker-images/blob/master/AI/vime/0.4.0-a5/24.03-lts-sp4/Dockerfile)| Vime 0.4.0 for Atlas A5 (`ascend950dt_9582`), CANN 9.2.1, openEuler 24.03-LTS-SP4 | arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on the target chip (`a3` or `a5`).

- Pull the `openeuler/vime` image from docker

	```bash
	docker pull openeuler/vime:{Tag}
	```

- Start a container with Ascend NPUs (8-NPU example)

	```bash
	docker run -dit \
	  --privileged \
	  --name vime-npu \
	  --net=host \
	  --shm-size=256g \
	  --device /dev/davinci0 \
	  --device /dev/davinci1 \
	  --device /dev/davinci2 \
	  --device /dev/davinci3 \
	  --device /dev/davinci4 \
	  --device /dev/davinci5 \
	  --device /dev/davinci6 \
	  --device /dev/davinci7 \
	  --device /dev/davinci_manager \
	  --device /dev/devmm_svm \
	  --device /dev/hisi_hdc \
	  -v /usr/local/dcmi:/usr/local/dcmi \
	  -v /usr/local/bin/npu-smi:/usr/local/bin/npu-smi \
	  -v /usr/local/Ascend/driver/lib64/:/usr/local/Ascend/driver/lib64/ \
	  -v /usr/local/Ascend/driver/version.info:/usr/local/Ascend/driver/version.info \
	  -v /usr/local/Ascend/driver/tools/hccn_tool:/usr/local/Ascend/driver/tools/hccn_tool \
	  -v /etc/ascend_install.info:/etc/ascend_install.info \
	  -v /etc/hccn.conf:/etc/hccn.conf \
	  -v /your/workspace:/workspace \
	  -v /your/cache:/root/.cache \
	  openeuler/vime:{Tag} bash
	```

- Enter the container and verify the NPU environment

	```bash
	docker exec -it vime-npu bash
	source /usr/local/Ascend/ascend-toolkit/set_env.sh
	source /usr/local/Ascend/nnal/atb/set_env.sh
	python3 -c 'import torch, torch_npu, vllm, vllm_ascend, vime, vllm_router, torch_memory_saver; print("NPU available:", torch.npu.is_available(), "count:", torch.npu.device_count())'
	```

- Run the built-in 8-NPU Qwen3-4B GRPO training example

	```bash
	export MODEL_ROOT=/root/.cache/vime
	mkdir -p "${MODEL_ROOT}/models" "${MODEL_ROOT}/datasets"
	hf download Qwen/Qwen3-4B --local-dir "${MODEL_ROOT}/models/Qwen3-4B"
	hf download --repo-type dataset zhuzilin/dapo-math-17k --local-dir "${MODEL_ROOT}/datasets/dapo-math-17k"
	cd /root/vime
	DATA_ROOT="${MODEL_ROOT}" bash scripts/run-qwen3-4B-npu.sh 2>&1 | tee /root/vime/train_qwen3_4b_vllm.log
	```

	See the upstream [Vime NPU tutorial](https://github.com/vllm-project/vime/blob/main/docs/zh/platform_support/npu_tutorial.md) for additional examples.

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://atomgit.com/openeuler/openeuler-docker-images).
