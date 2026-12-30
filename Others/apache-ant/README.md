# Quick reference

- The official Apache Ant docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# apache-ant | openEuler
Current Apache Ant docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Ant is a Java based build tool. In theory it is kind of like "make" without makes wrinkles and with the full portability of pure java code.

Learn more on [Apache Ant](https://ant.apache.org/).

# Supported tags and respective Dockerfile links
The tag of each `apache-ant` docker image is consist of the version of `apache-ant` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [1.10.18-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/apache-ant/1.10.18/24.03-lts-sp4/Dockerfile) | Apache Ant 1.10.18 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/apache-ant` image from docker

	```bash
	docker pull openeuler/apache-ant:{Tag}
	```

- Run Ant in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/apache-ant:{Tag}
	```

- Start an Apache Ant container

	```bash
	docker run -it --name my-ant --entrypoint /bin/bash openeuler/apache-ant:{Tag}
	```

- View container running logs

	```bash
	docker logs -f my-ant
	```

- To get an interactive shell

	```bash
	docker exec -it my-ant /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
