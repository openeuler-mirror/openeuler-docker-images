# Quick reference

- The official Sphinx docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Sphinx | openEuler
Current Sphinx docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

**Sphinx makes it easy to create intelligent and beautiful documentation.**

Sphinx uses reStructuredText as its markup language, and many of its strengths come from the power and straightforwardness of reStructuredText and its parsing and translating suite, the Docutils.

Learn more on [Sphinx — Sphinx documentation](https://www.sphinx-doc.org/).

# Supported tags and respective Dockerfile links
The tag of each `sphinx` docker image is consist of the version of `Sphinx` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[9.2.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/sphinx/9.2.0/24.03-lts-sp4/Dockerfile) | Sphinx 9.2.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/sphinx` image from docker

	```bash
	docker pull openeuler/sphinx:{Tag}
	```

- Display the installed Sphinx version

	```bash
	docker run --rm openeuler/sphinx:{Tag} sphinx-build --version
	```

- Set up a documentation source directory in the current directory

	```bash
	docker run --rm -it -v "$PWD":/workspace -w /workspace openeuler/sphinx:{Tag} sphinx-quickstart
	```

- Build HTML documentation

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/sphinx:{Tag} sphinx-build -M html . _build
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-sphinx openeuler/sphinx:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-sphinx
	```

- To get an interactive shell

	```bash
	docker exec -it my-sphinx bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
