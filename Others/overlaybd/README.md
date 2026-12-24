# Quick reference

- The official overlaybd docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# overlaybd | openEuler

Current overlaybd docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Overlaybd (overlay block device) is a novel layering block-level image format, which is design for container, secure container and applicable to virtual machine. And it is an open-source implementation of paper [DADI: Block-Level Image Service for Agile and Elastic Application Deployment. USENIX ATC'20](https://www.usenix.org/conference/atc20/presentation/li-huiba).

Overlaybd is based on [PhotonLibOS](https://github.com/alibaba/PhotonLibOS), which is a high-efficiency LibOS framework.

Overlaybd has 2 core component:
* **Overlaybd** is a block-device based image format, provideing a merged view of a sequence of block-based layers as a virtual block device. The LBA lookup algorithm employs a linearized B+ tree and AVX-512 to optimize performance, significantly accelerating search speed up to 10X. [Lookup Performance](https://github.com/containerd/overlaybd/blob/main/docs/lsmt_lookup.md)

* **Zfile** is a compression file format which support seekalbe online decompression.

This repository is an implementation of overlaybd based on [TCMU](https://www.kernel.org/doc/Documentation/target/tcmu-design.txt).

This software is distributed under the Apache License, Version 2.0.

Learn more on [Overlay Block Device](https://containerd.github.io/overlaybd/).

# Supported tags and respective Dockerfile links

The tag of each `overlaybd` docker image is consist of the version of `overlaybd` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.0.19-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/overlaybd/1.0.19/24.03-lts-sp4/Dockerfile) | overlaybd 1.0.19 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/overlaybd` image from docker

	```bash
	docker pull openeuler/overlaybd:{Tag}
	```

- Start the overlaybd-tcmu daemon (load the `target_core_user` kernel module on the host and mount configfs)

	```bash
	docker run -d --name my-overlaybd --privileged -v /sys/kernel/config:/sys/kernel/config openeuler/overlaybd:{Tag}
	```

- View the container logs

	```bash
	docker logs -f my-overlaybd
	```

- To get an interactive shell

	```bash
	docker exec -it my-overlaybd bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
