# Quick reference

- The official gzip docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Gzip | openEuler
Current gzip docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

gzip (GNU zip) is a compression utility designed as a replacement for 'compress'. Its main advantages over compress are much better compression and freedom from patented algorithms. The GNU Project uses it as the standard compression program for its system.

Learn more on [Gzip - GNU Project - Free Software Foundation](https://www.gnu.org/software/gzip/).

# Supported tags and respective Dockerfile links
The tag of each `gzip` docker image is consist of the version of `gzip` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.15-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gzip/1.15/24.03-lts-sp4/Dockerfile) | gzip 1.15 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/gzip` image from docker

	```bash
	docker pull openeuler/gzip:{Tag}
	```

- Check the installed gzip version

	```bash
	docker run --rm openeuler/gzip:{Tag} gzip --version
	```

- Compress and decompress data

	```bash
	docker run --rm openeuler/gzip:{Tag} bash -c 'echo "hello gzip" | gzip -c | gunzip -c'
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-gzip openeuler/gzip:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-gzip
	```

- To get an interactive shell

	```bash
	docker exec -it my-gzip bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
