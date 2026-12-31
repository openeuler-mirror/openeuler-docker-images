# Quick reference

- The official NIXL docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# NIXL | openEuler

Current NIXL docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

NVIDIA Inference Xfer Library (NIXL) is targeted for accelerating point to point communications in AI inference frameworks such as NVIDIA Dynamo, while providing an abstraction over various types of memory (e.g., CPU and GPU) and storage (e.g., file, block and object store) through a modular plug-in architecture.

This image provides the NIXL C++ library, backend plugins, and Python bindings built from source on openEuler. The Python package can be imported as `nixl`, and NIXL agents use the UCX and POSIX backends by default when available.

Learn more on [Overview | NIXL Documentation](https://docs.nvidia.com/nixl/).

# Supported tags and respective Dockerfile links

The tag of each `nixl` docker image is consist of the version of `nixl` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
| [1.6.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/nixl/1.6.0/24.03-lts-sp4/Dockerfile) | NIXL 1.6.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
| [1.6.0-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/nixl/1.6.0/24.03-lts-sp5/Dockerfile) | NIXL 1.6.0 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/nixl` image from docker

	```bash
	docker pull openeuler/nixl:{Tag}
	```

- Start a NIXL container

	```bash
	docker run -it --name my-nixl openeuler/nixl:{Tag}
	```

- Verify the Python bindings

	```bash
	docker run --rm openeuler/nixl:{Tag} python3 -c "import nixl; agent = nixl.nixl_agent('agent1')"
	```

- View container logs

	```bash
	docker logs -f my-nixl
	```

- Open an interactive shell

	```bash
	docker exec -it my-nixl /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
