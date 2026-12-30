# Quick reference

- The official libdrm docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Libdrm | openEuler
Current libdrm docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

libdrm - userspace library for drm

This is libdrm, a userspace library for accessing the DRM, direct rendering manager, on Linux, BSD and other operating systems that support the ioctl interface.

Learn more on [libdrm - userspace library for drm](https://gitlab.freedesktop.org/mesa/drm).

# Supported tags and respective Dockerfile links
The tag of each `libdrm` docker image is consist of the version of `libdrm` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.4.129-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/libdrm/2.4.129/24.03-lts-sp4/Dockerfile) | libdrm 2.4.129 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/libdrm` image from docker

	```bash
	docker pull openeuler/libdrm:{Tag}
	```

- Check the installed libdrm version

	```bash
	docker run --rm openeuler/libdrm:{Tag} pkg-config --modversion libdrm
	```

- Show the compiler and linker flags for the libdrm library

	```bash
	docker run --rm openeuler/libdrm:{Tag} pkg-config --cflags --libs libdrm
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-libdrm openeuler/libdrm:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-libdrm
	```

- To get an interactive shell

	```bash
	docker exec -it my-libdrm bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
