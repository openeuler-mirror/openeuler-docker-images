# Quick reference

- The official GDB docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# GDB | openEuler
Current GDB docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

GDB, the GNU Project debugger, allows you to see what is going on inside another program while it executes -- or what another program was doing at the moment it crashed.

Learn more on [GDB: The GNU Project Debugger](https://www.gnu.org/software/gdb/).

# Supported tags and respective Dockerfile links
The tag of each `gdb` docker image is consist of the version of `gdb` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[18.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gdb/18.1/24.03-lts-sp4/Dockerfile) | gdb 18.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/gdb` image from docker

	```bash
	docker pull openeuler/gdb:{Tag}
	```

- Display the GDB version

	```bash
	docker run --rm openeuler/gdb:{Tag} gdb --version
	```

- Run GDB interactively

	```bash
	docker run -it --rm openeuler/gdb:{Tag} gdb
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/gdb:{Tag} bash
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-gdb openeuler/gdb:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-gdb
	```

- To get an interactive shell

	```bash
	docker exec -it my-gdb bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
