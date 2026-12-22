# Quick reference

- The official libva docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Libva | openEuler
Current libva docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Libva is an implementation for VA-API (Video Acceleration API)

VA-API is an open-source library and API specification, which provides access to graphics hardware acceleration capabilities for video processing. It consists of a main library and driver-specific acceleration backends for each supported hardware vendor.

Learn more on [VA-API: Video Acceleration (VA) API](http://intel.github.io/libva/).

# Supported tags and respective Dockerfile links
The tag of each `libva` docker image is consist of the version of `libva` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.24.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/libva/2.24.1/24.03-lts-sp4/Dockerfile) | libva 2.24.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/libva` image from docker

	```bash
	docker pull openeuler/libva:{Tag}
	```

- Check the installed libva package version

	```bash
	docker run --rm openeuler/libva:{Tag} pkg-config --variable=libva_version libva
	```

- Check the installed VA-API version

	```bash
	docker run --rm openeuler/libva:{Tag} pkg-config --modversion libva
	```

- Show the compiler and linker flags for the libva library

	```bash
	docker run --rm openeuler/libva:{Tag} pkg-config --cflags --libs libva
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-libva openeuler/libva:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-libva
	```

- To get an interactive shell

	```bash
	docker exec -it my-libva bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
