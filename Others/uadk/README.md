# Quick reference

- The official UADK docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# UADK | openEuler
Current UADK docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

UADK (User Space Accelerator Development Kit) is a unified framework that provides user applications with access to hardware accelerators. It abstracts hardware-specific details and provides a consistent API so that developers can use dedicated hardware accelerators for encryption, compression, and data processing without managing the complexity of hardware interaction.

Learn more on [GitHub - Linaro/uadk](https://github.com/Linaro/uadk).

# Supported tags and respective Dockerfile links
The tag of each `uadk` docker image is consist of the version of `uadk` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.12-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/uadk/2.12/24.03-lts-sp4/Dockerfile) | uadk 2.12 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/uadk` image from docker

	```bash
	docker pull openeuler/uadk:{Tag}
	```

- Show the installed UADK library version

	```bash
	docker run --rm openeuler/uadk:{Tag} uadk_tool dfx --version
	```

- Show the uadk_tool help

	```bash
	docker run --rm openeuler/uadk:{Tag} uadk_tool
	```

- Run the compression benchmark

	The benchmark requires a compatible hardware accelerator and UACCE kernel support on the host.

	```bash
	docker run --rm openeuler/uadk:{Tag} \
	    uadk_tool benchmark --alg zlib --mode sva --opt 0 --sync \
	    --pktlen 4096 --seconds 5 --thread 1 --multi 1 --ctxnum 1 --prefetch
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-uadk openeuler/uadk:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-uadk
	```

- To get an interactive shell

	```bash
	docker exec -it my-uadk bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
