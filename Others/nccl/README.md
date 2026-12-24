# Quick reference

- The official NCCL docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# nccl | openEuler

Current NCCL docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

NCCL (pronounced "Nickel") is a stand-alone library of standard communication routines for GPUs, implementing all-reduce, all-gather, reduce, broadcast, reduce-scatter, as well as any send/receive based communication pattern. It has been optimized to achieve high bandwidth on platforms using PCIe, NVLink, NVswitch, as well as networking using InfiniBand Verbs or TCP/IP sockets. NCCL supports an arbitrary number of GPUs installed in a single node or across multiple nodes, and can be used in either single- or multi-process (e.g., MPI) applications.

Learn more on [NVIDIA Collective Communications Library (NCCL) | NVIDIA Developer](https://developer.nvidia.com/nccl).

# Supported tags and respective Dockerfile links

The tag of each `nccl` docker image is consist of the version of NCCL and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [2.32.7-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/nccl/2.32.7/24.03-lts-sp4/Dockerfile) | NCCL 2.32.7 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/nccl` image from docker

	```bash
	docker pull openeuler/nccl:{Tag}
	```

- Run with an interactive shell

	You can start the container with an interactive shell to compile and run your own code using NCCL.

	```bash
	docker run -it --rm openeuler/nccl:{Tag} bash
	```

- Check the installed NCCL version

	```bash
	docker run --rm openeuler/nccl:{Tag} pkg-config --modversion nccl
	```

- Show the compiler and linker flags for NCCL

	```bash
	docker run --rm openeuler/nccl:{Tag} pkg-config --cflags --libs nccl
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-nccl openeuler/nccl:{Tag} sleep infinity
	```

- View the container running logs

	```bash
	docker logs -f my-nccl
	```

- To get an interactive shell in the running container

	```bash
	docker exec -it my-nccl bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
