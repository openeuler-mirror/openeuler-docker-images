# Quick reference

- The official ptyprocess docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Ptyprocess | openEuler
Current ptyprocess docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Launch a subprocess in a pseudo terminal (pty), and interact with both the process and its pty.

Learn more on [Ptyprocess — Ptyprocess 0.7 documentation](https://ptyprocess.readthedocs.io/en/latest/).

# Supported tags and respective Dockerfile links
The tag of each `ptyprocess` docker image is consist of the version of `ptyprocess` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[0.7.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/ptyprocess/0.7.0/24.03-lts-sp4/Dockerfile) | ptyprocess 0.7.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/ptyprocess` image from docker

	```bash
	docker pull openeuler/ptyprocess:{Tag}
	```

- Display the installed ptyprocess version

	```bash
	docker run --rm openeuler/ptyprocess:{Tag} python3 -c "import ptyprocess; print(ptyprocess.__version__)"
	```

- Run a subprocess in a pseudo terminal

	```bash
	docker run --rm openeuler/ptyprocess:{Tag} python3 -c "from ptyprocess import PtyProcessUnicode; p = PtyProcessUnicode.spawn(['echo', 'hello']); print(p.read())"
	```

- Start a container for interactive use

	```bash
	docker run -dit --name my-ptyprocess openeuler/ptyprocess:{Tag} bash
	```

- View the container logs

	```bash
	docker logs -f my-ptyprocess
	```

- To get an interactive shell

	```bash
	docker exec -it my-ptyprocess bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
