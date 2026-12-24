# Quick reference

- The official ImageJ docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# ImageJ | openEuler

Current ImageJ docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

ImageJ is public domain software for processing and analyzing scientific images. It is written in Java, which allows it to run on many different platforms.

Learn more on [ImageJ](https://imagej.net/software/imagej/).

# Supported tags and respective Dockerfile links

The tag of each `imagej` docker image is consist of the version of `imagej` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [1.54-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/imagej/1.54/24.03-lts-sp4/Dockerfile) | ImageJ 1.54 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/imagej` image from docker

	```bash
	docker pull openeuler/imagej:{Tag}
	```

- Run an ImageJ macro headlessly

	```bash
	docker run --rm -v "$PWD":/data openeuler/imagej:{Tag} -batch /data/macro.ijm
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-imagej --entrypoint sleep openeuler/imagej:{Tag} infinity
	```

- View container running logs

	```bash
	docker logs -f my-imagej
	```

- To get an interactive shell

	```bash
	docker exec -it my-imagej /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
