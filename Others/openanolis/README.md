# Quick reference

- The official OpenAnolis Cloud Kernel docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# openanolis | openEuler
Current openanolis docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Linux kernel. There are several guides for kernel developers and users. These guides can be rendered in a number of formats, like HTML and PDF. Please read Documentation/admin-guide/README.rst first.

Learn more about OpenAnolis on [OpenAnolis代码库](https://openanolis.cn/sig/Cloud-Kernel).

# Supported tags and respective Dockerfile links
The tag of each `openanolis` docker image is consist of the version of `openanolis` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[6.6.102-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/openanolis/6.6.102/24.03-lts-sp4/Dockerfile) | OpenAnolis Cloud Kernel 6.6.102 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/openanolis` image from docker

	```bash
	docker pull openeuler/openanolis:{Tag}
	```

- Start an OpenAnolis Cloud Kernel container instance

	```bash
	docker run -d --name my-openanolis openeuler/openanolis:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs my-openanolis
	```

- Open a shell inside the container

	```bash
	docker exec -it my-openanolis bash
	```

- Inspect the kernel source tree and build artifacts

	```bash
	cd /opt/openanolis-6.6.102
	make kernelversion
	file vmlinux
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
