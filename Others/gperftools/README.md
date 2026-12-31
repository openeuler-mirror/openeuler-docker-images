# Quick reference

- The official gperftools docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# gperftools | openEuler
Current gperftools docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

gperftools is a collection of a high-performance multi-threaded malloc() implementation, plus some pretty nifty performance analysis tools.

Learn more on [Gperftools](https://gperftools.github.io/gperftools/).

# Supported tags and respective Dockerfile links
The tag of each `gperftools` docker image is consist of the version of `gperftools` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.19.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gperftools/2.19.3/24.03-lts-sp4/Dockerfile) | gperftools 2.19.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/gperftools` image from docker

	```bash
	docker pull openeuler/gperftools:{Tag}
	```

- Check the installed gperftools library version

	```bash
	docker run --rm openeuler/gperftools:{Tag} pkg-config --modversion libtcmalloc
	```

- Show the compiler and linker flags for the tcmalloc library

	```bash
	docker run --rm openeuler/gperftools:{Tag} pkg-config --cflags --libs libtcmalloc
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-gperftools openeuler/gperftools:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-gperftools
	```

- To get an interactive shell

	```bash
	docker exec -it my-gperftools bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
