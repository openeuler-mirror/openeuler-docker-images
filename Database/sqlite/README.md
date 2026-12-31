# Quick reference

- The official SQLite docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).
# SQLite | openEuler
Current SQLite docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

SQLite is a C-language library that implements a small, fast, self-contained, high-reliability, full-featured, SQL database engine. SQLite is the most used database engine in the world. SQLite is built into all mobile phones and most computers and comes bundled inside countless other applications that people use every day.

Learn more on [SQLite Home Page](https://sqlite.org/).

# Supported tags and respective Dockerfile links
The tag of each `sqlite` docker image is consist of the version of `sqlite` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[3.55.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Database/sqlite/3.55.0/24.03-lts-sp4/Dockerfile) | sqlite 3.55.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/sqlite` image from docker

	```bash
	docker pull openeuler/sqlite:{Tag}
	```

- Run the `sqlite3` command-line shell

	```bash
	docker run -it --rm openeuler/sqlite:{Tag} sqlite3 /workspace/example.db
	```

- Execute a SQL statement directly

	```bash
	docker run --rm openeuler/sqlite:{Tag} sqlite3 :memory: "SELECT sqlite_version();"
	```

- View container logs

	```bash
	docker logs -f my-sqlite
	```

- Execute a command in a running container

	```bash
	docker exec -it my-sqlite sqlite3 --version
	```

- Open an interactive shell

	```bash
	docker run -it --rm openeuler/sqlite:{Tag} bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
