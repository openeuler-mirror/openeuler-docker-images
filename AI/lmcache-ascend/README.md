# Quick reference

- The official LMCache-Ascend docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community)

# LMCache-Ascend | openEuler

Current LMCache-Ascend docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

LMCache-Ascend is a community maintained plugin for running LMCache on the Ascend NPU.

This image ships LMCache-Ascend 0.5.9 with LMCache 0.5.6, built from source on top of vLLM-Ascend 0.23.0 (torch_npu 2.10.0.post4, CANN 9.1.0, Python 3.12) on openEuler 24.03-LTS-SP4. Follow the upstream [Ascend NPU](https://docs.lmcache.ai/platform/devices/npu/index.html) and [LMCache-Driven Mode](https://docs.lmcache.ai/platform/devices/npu/lmcache_driven.html) documentation to run the LMCache server and vLLM-Ascend with the `LMCacheMPConnector`.

# Supported tags and respective Dockerfile links

The tag of each LMCache-Ascend docker image is consist of the version of LMCache-Ascend and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
|[0.5.9-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/lmcache-ascend/0.5.9/24.03-lts-sp4/Dockerfile)| LMCache-Ascend 0.5.9 (LMCache 0.5.6, vLLM-Ascend 0.23.0, CANN 9.1.0) on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[0.5.9-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/lmcache-ascend/0.5.9/24.03-lts-sp5/Dockerfile)| LMCache-Ascend 0.5.9 (LMCache 0.5.6, vLLM-Ascend 0.23.0, CANN 9.1.0) on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/lmcache-ascend` image from docker

	```bash
	docker pull openeuler/lmcache-ascend:{Tag}
	```

- Start a container with the Ascend NPU devices and driver mounted

	```bash
	docker run --rm -it \
		--name my-lmcache-ascend \
		--device /dev/davinci0 \
		--device /dev/davinci_manager \
		--device /dev/devmm_svm \
		--device /dev/hisi_hdc \
		-v /usr/local/dcmi:/usr/local/dcmi \
		-v /usr/local/bin/npu-smi:/usr/local/bin/npu-smi \
		-v /usr/local/Ascend/driver/lib64/:/usr/local/Ascend/driver/lib64/ \
		-v /usr/local/Ascend/driver/version.info:/usr/local/Ascend/driver/version.info \
		-v /etc/ascend_install.info:/etc/ascend_install.info \
		-p 8000:8000 \
		-e ASCEND_RT_VISIBLE_DEVICES=0 \
		-e VLLM_TARGET_DEVICE=npu \
		openeuler/lmcache-ascend:{Tag} bash
	```

	Replace `/dev/davinci0` and `ASCEND_RT_VISIBLE_DEVICES` with the NPU devices allocated to the container.

- View container logs

	```bash
	docker logs -f my-lmcache-ascend
	```

- Open an interactive shell

	```bash
	docker exec -it my-lmcache-ascend /bin/bash
	```

- Verify the installation inside the container

	```bash
	python3 -c "import importlib.metadata as m; print(m.version('lmcache')); print(m.version('lmcache-ascend'))"
	python3 -c "import lmcache_ascend"
	```

- Start the LMCache server for dense GQA/MHA models

	```bash
	lmcache server \
		--chunk-size 128 \
		--l1-size-gb 50 \
		--eviction-policy LRU
	```

	Wait for `LMCache INFO: LMCache gRPC cache server is running on localhost:5555` and `INFO: Uvicorn running on http://127.0.0.1:8080`, then start vLLM-Ascend with the `LMCacheMPConnector` KV transfer connector as described in the upstream documentation. For DeepSeek-V4, use `--chunk-size 4096` as documented upstream.

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
