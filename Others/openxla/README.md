# Quick reference

- The official OpenXLA XLA docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# OpenXLA | openEuler
Current OpenXLA docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

XLA (Accelerated Linear Algebra) is an open-source machine learning (ML) compiler for GPUs, CPUs, and ML accelerators.

The XLA compiler takes models from popular ML frameworks such as PyTorch, TensorFlow, and JAX, and optimizes them for high-performance execution across different hardware platforms including GPUs, CPUs, and ML accelerators.

Learn more on [OpenXLA Project](https://openxla.org/xla).

# Supported tags and respective Dockerfile links
The tag of each `openxla` docker image is consist of the version of `openxla` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[98aa813-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/openxla/98aa813/24.03-lts-sp4/Dockerfile) | XLA 98aa813 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/openxla` image from docker

	```bash
	docker pull openeuler/openxla:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/openxla:{Tag} bash
	```

- Build XLA for the CPU backend

	The XLA source tree at commit 98aa813 is pre-configured for the CPU backend with Bazelisk 1.22.0 and Bazel 8.8.2.

	```bash
	bazel build --spawn_strategy=sandboxed --test_output=all //xla/...
	```

- Reconfigure and build XLA for GPU/CUDA

	```bash
	python3 ./configure.py --backend=CUDA
	bazel build --spawn_strategy=sandboxed --test_output=all //xla/...
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-openxla openeuler/openxla:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-openxla
	```

- Open an interactive shell in a running container

	```bash
	docker exec -it my-openxla /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
