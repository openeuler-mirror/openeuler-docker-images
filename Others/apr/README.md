# Quick reference

- The official APR (Apache Portable Runtime Library) docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# APR (Apache Portable Runtime Library) | openEuler
Current APR (Apache Portable Runtime Library) docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The Apache Portable Runtime Library provides a predictable and consistent interface to underlying platform-specific implementations, with an API to which software developers may code and be assured of predictable if not identical behavior regardless of the platform on which their software is built, relieving them of the need to code special-case conditions to work around or take advantage of platform-specific deficiencies or features.

Learn more about APR on [Welcome! – The Apache Portable Runtime Project](https://apr.apache.org/).

# Supported tags and respective Dockerfile links
The tag of each `apr` docker image is consist of the version of `apr` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.7.6-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/apr/1.7.6/24.03-lts-sp4/Dockerfile) | apr 1.7.6 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/apr` image from docker

	```bash
	docker pull openeuler/apr:{Tag}
	```

- Run the `apr-1-config` tool to print the APR version

	```bash
	docker run --rm openeuler/apr:{Tag} apr-1-config --version
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/apr:{Tag} bash
	```

- Start a container in the background

	```bash
	docker run -d --name my-apr openeuler/apr:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-apr
	```

- Enter the running container

	```bash
	docker exec -it my-apr bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
