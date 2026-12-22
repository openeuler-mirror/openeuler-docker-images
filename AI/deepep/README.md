# Quick reference

- The official DeepEP docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# DeepEP | openEuler

Current DeepEP docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

DeepEP is a communication library tailored for Mixture-of-Experts (MoE) and expert parallelism (EP). It provides high-throughput and low-latency all-to-all GPU kernels, which are also known as MoE dispatch and combine. The library also supports low-precision operations, including FP8.

To align with the group-limited gating algorithm proposed in the [DeepSeek-V3](https://github.com/deepseek-ai/DeepSeek-V3) paper, DeepEP offers a set of kernels optimized for asymmetric-domain bandwidth forwarding, such as forwarding data from NVLink domain to RDMA domain. These kernels deliver high throughput, making them suitable for both training and inference prefilling tasks. Additionally, they support SM (Streaming Multiprocessors) number control.

This image is built with CUDA 12.8.0, PyTorch 2.9.1 and NVSHMEM 3.3.9, and requires Ampere (SM80) or Hopper (SM90) GPUs with NVLink for intranode communication and RDMA network for internode communication.

# Supported tags and respective Dockerfile links

The tag of each DeepEP docker image consists of the version of DeepEP and the version of the basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
|[1.2.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepep/1.2.1/24.03-lts-sp4/Dockerfile)| DeepEP 1.2.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/deepep` image from docker

	```bash
	docker pull openeuler/deepep:{Tag}
	```

- Start a DeepEP container

	```bash
	docker run -dit --name my-deepep --gpus all openeuler/deepep:{Tag}
	```

- Container startup options

	| Option | Description |
	|--|--|
	| `--name my-deepep` | Names the container `my-deepep`. |
	| `--gpus all` | The specified container can access all GPU devices, you can also specify a specific GPU, such as `--gpus '"device=0,1"'`. |
	| `-dit` | Starts the container in detached interactive mode with a terminal. |
	| `openeuler/deepep:{Tag}` | Specifies the Docker image to run, replace `{Tag}` with the specific version or tag of the `openeuler/deepep` image you want to use. |

- View container running logs

	```bash
	docker logs -f my-deepep
	```

- To get an interactive shell and verify the installation

	```bash
	docker exec -it my-deepep /bin/bash
	python3 -c "import torch, deep_ep; print(torch.__version__)"
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
