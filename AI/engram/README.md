# Quick reference

- The official Engram docker images

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community)

# Engram | openEuler

Current Engram docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

This repository contains the official implementation for the paper: **[Conditional Memory via Scalable Lookup: A New Axis of Sparsity for Large Language Models](https://github.com/deepseek-ai/Engram)**.

Engram is a module that modernizes classic N-gram embeddings for O(1) lookup. This image ships the upstream demonstration implementation `engram_demo_v1.py` together with Python 3.11, PyTorch, NumPy, Transformers and SymPy on openEuler 24.03-LTS-SP4.

# Supported tags and respective Dockerfile links

The tag of each Engram docker image consists of the Engram version and the version of the base image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
|[7299a05-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/engram/7299a05/24.03-lts-sp4/Dockerfile)| Engram 7299a05 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/engram` image from docker

	```bash
	docker pull openeuler/engram:{Tag}
	```

- Start an Engram container

	```bash
	docker run -itd --name my-engram openeuler/engram:{Tag}
	```

- View container running logs

	```bash
	docker logs -f my-engram
	```

- To get an interactive shell and run the upstream demonstration

	```bash
	docker exec -it my-engram /bin/bash
	python3 engram_demo_v1.py
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
