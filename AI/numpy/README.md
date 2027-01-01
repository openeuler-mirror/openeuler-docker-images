# Quick reference

- The official NumPy docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community)

# numpy | openEuler

Current NumPy docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

NumPy is the fundamental package for scientific computing with Python.

It provides:

- a powerful N-dimensional array object
- sophisticated (broadcasting) functions
- tools for integrating C/C++ and Fortran code
- useful linear algebra, Fourier transform, and random number capabilities

Learn more on [NumPy](https://numpy.org/).

# Supported tags and respective Dockerfile links

The tag of each NumPy docker image consists of the version of NumPy and the version of the basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
|[2.6.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/numpy/2.6.0/24.03-lts-sp4/Dockerfile)| NumPy 2.6.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[2.6.0-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/numpy/2.6.0/24.03-lts-sp5/Dockerfile)| NumPy 2.6.0 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/numpy` image from docker

	```bash
	docker pull openeuler/numpy:{Tag}
	```

- Start a container

	```bash
	docker run -d --name my-numpy -v /path/to/data:/data openeuler/numpy:{Tag} sleep infinity
	```

- View container running logs

	```bash
	docker logs -f my-numpy
	```

- To get an interactive shell

	```bash
	docker exec -it my-numpy /bin/bash
	```

Verify the installation inside the container:

	```bash
	python3 -c "import numpy as np; print(np.__version__)"
	```

Run a basic array computation:

	```bash
	python3 -c "import numpy as np; a = np.array([1, 2, 3]); print(a * 2)"
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
