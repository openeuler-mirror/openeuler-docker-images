# Quick reference

- The official OpenHPC docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# OpenHPC | openEuler

Current OpenHPC container images are built on [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

This stack provides a variety of common, pre-built ingredients required to deploy and manage an HPC Linux cluster including provisioning tools, resource management, I/O clients, runtimes, development tools, containers, and a variety of scientific libraries.

The 4.x series targets EL10 and openEuler 24.03. OpenHPC provides pre-built binaries via repositories for use with standard Linux package manager tools (e.g. dnf). This image installs the ohpc-release package, which includes the gpg keys for package signing and defines the URL locations for the base and update package repositories, together with the ohpc-base package and the Lmod module environment.

Learn more on [OpenHPC - Community Building Blocks for HPC Systems](https://openhpc.community/).

# Supported tags and respective Dockerfile links
The tag of each OpenHPC docker image is consist of the version of OpenHPC and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[4.2.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/openhpc/4.2.1/24.03-lts-sp4/Dockerfile) | OpenHPC 4.2.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
Here, you can select the corresponding `{Tag}` by their requirements.

- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Pull the `openeuler/openhpc` image from DockerHub:
	```
	docker pull openeuler/openhpc:{Tag}
	```
- Run the OpenHPC container and enter the environment:
	```
	docker run -it openeuler/openhpc:{Tag}
	```
- List the available OpenHPC modules inside the container:
	```
	module avail
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
