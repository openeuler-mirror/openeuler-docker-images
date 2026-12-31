# Quick reference

- The official GNU MP docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# gmp | openEuler
Current gmp docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

GNU MP is a library for arbitrary precision arithmetic, operating on signed integers, rational numbers, and floating point numbers. It has a rich set of functions, and the functions have a regular interface.

Learn more on [The GNU MP Bignum Library](https://gmplib.org/).

# Supported tags and respective Dockerfile links
The tag of each `gmp` docker image is consist of the version of `gmp` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[6.3.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gmp/6.3.0/24.03-lts-sp4/Dockerfile) | gmp 6.3.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/gmp` image from docker

	```bash
	docker pull openeuler/gmp:{Tag}
	```

- Check the installed GMP library version

	```bash
	docker run --rm openeuler/gmp:{Tag} pkg-config --modversion gmp
	```

- Show the compiler and linker flags for the GMP library

	```bash
	docker run --rm openeuler/gmp:{Tag} pkg-config --cflags --libs gmp
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-gmp openeuler/gmp:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-gmp
	```

- To get an interactive shell

	```bash
	docker exec -it my-gmp bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
