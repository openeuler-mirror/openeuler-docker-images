# Quick reference

- The official libgcrypt docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Libgcrypt | openEuler
Current libgcrypt docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Libgcrypt is a general purpose crypto library based on the code used in GnuPG. Libgcrypt depends on the library `libgpg-error`, which must be installed correctly before Libgcrypt is to be built. Libgcrypt is distributed under the LGPL, see the section "License" below for details.

Learn more on [Libgcrypt](https://www.gnupg.org/software/libgcrypt/index.html).

# Supported tags and respective Dockerfile links
The tag of each `libgcrypt` docker image is consist of the version of `libgcrypt` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.12.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/libgcrypt/1.12.5/24.03-lts-sp4/Dockerfile) | libgcrypt 1.12.5 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/libgcrypt` image from docker

	```bash
	docker pull openeuler/libgcrypt:{Tag}
	```

- Check the installed libgcrypt library version

	```bash
	docker run --rm openeuler/libgcrypt:{Tag} pkg-config --modversion libgcrypt
	```

- Show the compiler and linker flags for the libgcrypt library

	```bash
	docker run --rm openeuler/libgcrypt:{Tag} pkg-config --cflags --libs libgcrypt
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-libgcrypt openeuler/libgcrypt:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-libgcrypt
	```

- To get an interactive shell

	```bash
	docker exec -it my-libgcrypt bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
