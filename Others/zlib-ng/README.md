# Quick reference

- The official zlib-ng docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# zlib-ng | openEuler
Current zlib-ng docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

zlib-ng is a zlib data compression library for the next generation systems. It is a fork of zlib with optimizations, a zlib compatible API with support for dual-linking, a modernized native API based on zlib API, and support for CPU intrinsics when available.

Learn more on [GitHub - zlib-ng/zlib-ng](https://github.com/zlib-ng/zlib-ng).

# Supported tags and respective Dockerfile links
The tag of each `zlib-ng` docker image is consist of the version of `zlib-ng` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [2.3.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/zlib-ng/2.3.3/24.03-lts-sp4/Dockerfile) | zlib-ng 2.3.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/zlib-ng` image from docker

	```bash
	docker pull openeuler/zlib-ng:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/zlib-ng:{Tag} bash
	```

- Compress data with the installed minigzip utility

	```bash
	docker run --rm openeuler/zlib-ng:{Tag} sh -c 'echo hello | minigzip | minigzip -d'
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-zlib-ng openeuler/zlib-ng:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-zlib-ng
	```

- To get an interactive shell

	```bash
	docker exec -it my-zlib-ng bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
