# Quick reference

- The official IPython docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# IPython | openEuler
Current IPython docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

IPython (Interactive Python) is a command shell for interactive computing in multiple programming languages, originally developed for the Python programming language, that offers introspection, rich media, shell syntax, tab completion, and history.

Learn more on [Home | IPython](https://ipython.org/).

# Supported tags and respective Dockerfile links
The tag of each `ipython` docker image is consist of the version of `IPython` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[9.19.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/ipython/9.19.1/24.03-lts-sp4/Dockerfile) | IPython 9.19.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/ipython` image from docker

	```bash
	docker pull openeuler/ipython:{Tag}
	```

- Display the installed IPython version

	```bash
	docker run --rm openeuler/ipython:{Tag} ipython --version
	```

- Run an IPython command

	```bash
	docker run --rm openeuler/ipython:{Tag} ipython -c "print('Hello from IPython')"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-ipython openeuler/ipython:{Tag} sleep infinity
	```

- Start an interactive IPython session in the running container

	```bash
	docker exec -it my-ipython ipython
	```

- View the container logs

	```bash
	docker logs -f my-ipython
	```

- To get an interactive shell

	```bash
	docker exec -it my-ipython bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
