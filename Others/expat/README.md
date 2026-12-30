# Quick reference

- The official Expat docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Expat | openEuler
Current Expat docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

This is Expat, a C99 library for parsing XML 1.0 Fourth Edition, started by James Clark in 1997. Expat is a stream-oriented XML parser. This means that you register handlers with the parser before starting the parse. These handlers are called when the parser discovers the associated structures in the document being parsed. A start tag is an example of the kind of structures for which you may register handlers.

Learn more about Expat on [Welcome to Expat! · Expat XML parser](https://libexpat.github.io/).

# Supported tags and respective Dockerfile links
The tag of each `expat` docker image is consist of the version of `expat` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[2.11.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/expat/2.11.0/24.03-lts-sp4/Dockerfile) | expat 2.11.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/expat` image from docker

	```bash
	docker pull openeuler/expat:{Tag}
	```

- Run with an interactive shell

	You can start the container with an interactive shell to use Expat and the `xmlwf` tool.
	```bash
	docker run -it --rm openeuler/expat:{Tag} bash
	```

- Check the installed Expat version

	```bash
	xmlwf -v
	```

- Parse an XML file with `xmlwf`

	```bash
	xmlwf sample.xml
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-expat openeuler/expat:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-expat
	```

- Run a command inside the running container

	```bash
	docker exec -it my-expat xmlwf -v
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
