# Quick reference

- The official SCons docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# SCons | openEuler
Current SCons docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

SCons is an Open Source software construction tool which orchestrates the construction of software (and other tangible products such as documentation files) by determining which component pieces must be built or rebuilt and invoking the necessary commands to build them.

Learn more on [SCons: A software construction tool - SCons](https://scons.org/).

# Supported tags and respective Dockerfile links
The tag of each `scons` docker image is consist of the version of `scons` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[4.11.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/scons/4.11.1/24.03-lts-sp4/Dockerfile) | scons 4.11.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/scons` image from docker

	```bash
	docker pull openeuler/scons:{Tag}
	```

- Display the SCons version

	```bash
	docker run --rm openeuler/scons:{Tag} scons --version
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/scons:{Tag} bash
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-scons openeuler/scons:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-scons
	```

- To get an interactive shell

	```bash
	docker exec -it my-scons bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
