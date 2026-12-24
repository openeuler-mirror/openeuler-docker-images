# Quick reference

- The official CPython Docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# CPython | openEuler
Current CPython Docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Python is a programming language that lets you work quickly and integrate systems more effectively.

Learn more on [Welcome to Python.org](https://www.python.org/).

# Supported tags and respective Dockerfile links
The tag of each CPython Docker image is consist of the version of CPython and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[3.15.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/cpython/3.15.3/24.03-lts-sp4/Dockerfile) | CPython 3.15.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/cpython` image from Docker

	```bash
	docker pull openeuler/cpython:{Tag}
	```

- Start a CPython container in the background

	```bash
	docker run -d --name my-cpython openeuler/cpython:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-cpython
	```

- Enter an interactive shell in the container

	```bash
	docker exec -it my-cpython bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
