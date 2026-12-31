# Quick reference

- The official KVM docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# KVM | openEuler
Current KVM docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The Linux kernel is the core of any Linux operating system. It manages hardware, system resources, and provides the fundamental services for all other software.

This image provides the KVM upstream kernel source tree, the built kernel artifacts, and the `kvm_stat` utility.

Learn more on [The Linux Kernel Archives](https://www.kernel.org/).

# Supported tags and respective Dockerfile links
The tag of each `kvm` docker image is consist of the version of `kvm` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[7.2.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Cloud/kvm/7.2.1/24.03-lts-sp4/Dockerfile) | KVM 7.2.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/kvm` image from docker

	```bash
	docker pull openeuler/kvm:{Tag}
	```

- Start a KVM container instance

	```bash
	docker run -d --name my-kvm openeuler/kvm:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-kvm
	```

- Open a shell inside the container

	```bash
	docker exec -it my-kvm bash
	```

- Inspect the KVM kernel source tree and build artifacts

	```bash
	cd /opt/kvm-7.2.1
	make kernelversion
	file vmlinux
	```

- Show the `kvm_stat` utility help

	```bash
	docker exec -it my-kvm kvm_stat --help
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
