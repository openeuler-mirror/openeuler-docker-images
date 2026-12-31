# Quick reference

- The official LAPACK docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).
# lapack | openEuler
Current lapack docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

LAPACK is a library of Fortran subroutines for solving the most commonly occurring problems in numerical linear algebra.

The distribution contains (1) the Fortran source for LAPACK, and (2) its testing programs. It also contains (3) the Fortran reference implementation of the Basic Linear Algebra Subprograms (the Level 1, 2, and 3 BLAS) needed by LAPACK. However this code is intended for use only if there is no other implementation of the BLAS already available on your machine; the efficiency of LAPACK depends very much on the efficiency of the BLAS. It also contains (4) CBLAS, a C interface to the BLAS, and (5) LAPACKE, a C interface to LAPACK.

Learn more on [LAPACK — Linear Algebra PACKage](https://www.netlib.org/lapack/).

# Supported tags and respective Dockerfile links
The tag of each `lapack` docker image is consist of the version of `lapack` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[3.12.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/lapack/3.12.1/24.03-lts-sp4/Dockerfile) | LAPACK 3.12.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/lapack` image from docker

	```bash
	docker pull openeuler/lapack:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm --name my-lapack openeuler/lapack:{Tag} /bin/bash
	```

- View container running logs

	```bash
	docker logs -f my-lapack
	```

- To get an interactive shell of a running container

	```bash
	docker exec -it my-lapack /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
