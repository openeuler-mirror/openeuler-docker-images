# Quick reference

- The official libxml2 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# libxml2 | openEuler
Current libxml2 docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

libxml2 is an XML toolkit implemented in C, originally developed for the GNOME Project.

Learn more on [libxml2](https://gitlab.gnome.org/GNOME/libxml2).

# Supported tags and respective Dockerfile links
The tag of each `libxml2` docker image is consist of the version of `libxml2` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.15.4-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/libxml2/2.15.4/24.03-lts-sp4/Dockerfile) | libxml2 2.15.4 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/libxml2` image from docker

	```bash
	docker pull openeuler/libxml2:{Tag}
	```

- Check the installed libxml2 package version

	```bash
	docker run --rm openeuler/libxml2:{Tag} pkg-config --modversion libxml2
	```

- Check the installed xmllint version

	```bash
	docker run --rm openeuler/libxml2:{Tag} xmllint --version
	```

- Parse an XML string with xmllint

	```bash
	docker run --rm openeuler/libxml2:{Tag} sh -c 'echo "<root><item>hello</item></root>" | xmllint --noout --xpath "string(/root/item)" -'
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-libxml2 openeuler/libxml2:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-libxml2
	```

- To get an interactive shell

	```bash
	docker exec -it my-libxml2 bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
