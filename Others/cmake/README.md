# Quick reference

- The official CMake docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# CMake | openEuler
Current CMake docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

CMake is a cross-platform, open-source build system generator.

Learn more on [CMake - Upgrade Your Software Build System](https://cmake.org/).

# Supported tags and respective Dockerfile links
The tag of each `cmake` docker image is consist of the version of `cmake` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[4.5.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/cmake/4.5.2/24.03-lts-sp4/Dockerfile) | cmake 4.5.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/cmake` image from docker

	```bash
	docker pull openeuler/cmake:{Tag}
	```

- Display the CMake version

	```bash
	docker run --rm openeuler/cmake:{Tag} cmake --version
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/cmake:{Tag} bash
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-cmake openeuler/cmake:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-cmake
	```

- To get an interactive shell

	```bash
	docker exec -it my-cmake bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
