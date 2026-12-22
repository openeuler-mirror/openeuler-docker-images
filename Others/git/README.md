# Quick reference

- The official Git docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Git | openEuler
Current Git docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Git is a fast, scalable, distributed revision control system with an unusually rich command set that provides both high-level operations and full access to internals.

Learn more about Git on [Git](https://git-scm.com/).

# Supported tags and respective Dockerfile links
The tag of each `git` docker image is consist of the version of `git` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.98.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/git/2.98.0/24.03-lts-sp4/Dockerfile) | git 2.98.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/git` image from docker

	```bash
	docker pull openeuler/git:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/git:{Tag} bash
	```

- Run a git command directly

	```bash
	docker run --rm openeuler/git:{Tag} git --version
	```

- View container logs

	Start a container in the background and view its logs:

	```bash
	docker run -d --name git-container openeuler/git:{Tag} sleep infinity
	docker logs git-container
	```

- Execute commands in a running container

	```bash
	docker exec -it git-container git --version
	```

- Basic usage in the container

	```bash
	git init myrepo
	cd myrepo
	git config user.email "user@example.com"
	git config user.name "User"
	echo "hello" > README.md
	git add README.md
	git commit -m "Initial commit"
	git log --oneline
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
