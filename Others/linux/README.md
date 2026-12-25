# Quick reference

- The official Linux kernel docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Linux | openEuler
Current Linux docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The Linux kernel is the core of any Linux operating system. It manages hardware, system resources, and provides the fundamental services for all other software.

Learn more about Linux on [The Linux Kernel Archives](https://www.kernel.org/).

# Supported tags and respective Dockerfile links
The tag of each `linux` docker image is consist of the version of `linux` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[7.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/linux/7.3/24.03-lts-sp4/Dockerfile) | Linux 7.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[7.4-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/linux/7.4/22.03-lts-sp4/Dockerfile) | Linux 7.4 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[7.4-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/linux/7.4/24.03-lts-sp1/Dockerfile) | Linux 7.4 on openEuler 24.03-LTS-SP1 | amd64, arm64 |
|[7.4-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/linux/7.4/24.03-lts-sp3/Dockerfile) | Linux 7.4 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[7.4-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/linux/7.4/24.03-lts-sp4/Dockerfile) | Linux 7.4 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/linux` image from docker

	```bash
	docker pull openeuler/linux:{Tag}
	```

- Start a Linux kernel container instance

	```bash
	docker run -d --name my-linux openeuler/linux:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs my-linux
	```

- Open a shell inside the container

	```bash
	docker exec -it my-linux bash
	```

- Inspect the kernel source tree and build artifacts

	```bash
	cd /opt/linux-7.3
	make kernelversion
	file vmlinux
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
