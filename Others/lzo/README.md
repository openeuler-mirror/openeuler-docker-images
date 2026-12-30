# Quick reference

- The official lzo docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# lzo | openEuler
Current lzo docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

LZO is a portable lossless data compression library written in ANSI C. It offers pretty fast compression and extremely fast decompression.

Learn more on [oberhumer.com: LZO real-time data compression library](https://www.oberhumer.com/opensource/lzo/).

# Supported tags and respective Dockerfile links
The tag of each `lzo` docker image is consist of the version of `lzo` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.10-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/lzo/2.10/24.03-lts-sp4/Dockerfile) | lzo 2.10 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/lzo` image from docker

	```bash
	docker pull openeuler/lzo:{Tag}
	```

- Check the installed lzo version

	```bash
	docker run --rm openeuler/lzo:{Tag} pkg-config --modversion lzo2
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-lzo openeuler/lzo:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-lzo
	```

- To get an interactive shell

	```bash
	docker exec -it my-lzo bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
