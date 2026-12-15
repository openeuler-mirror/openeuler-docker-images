# Quick reference

- The official PCRE2 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# PCRE2 | openEuler
Current PCRE2 docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

PCRE2 is a re-working of the original PCRE1 library to provide an entirely new API. Since its initial release in 2015, there has been further development of the code and it now differs from PCRE1 in more than just the API. There are new features, and the internals have been improved. The original PCRE1 library is now obsolete and no longer maintained.

Learn more on [PCRE - Perl Compatible Regular Expressions](https://www.pcre.org/).

# Supported tags and respective Dockerfile links
The tag of each `pcre2` docker image is consist of the version of `pcre2` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[10.50-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/pcre2/10.50/24.03-lts-sp4/Dockerfile) | pcre2 10.50 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/pcre2` image from docker

	```bash
	docker pull openeuler/pcre2:{Tag}
	```

- Check the installed PCRE2 version

	```bash
	docker run --rm openeuler/pcre2:{Tag} pcre2-config --version
	```

- Show the compiler and linker flags for the 8-bit PCRE2 library

	```bash
	docker run --rm openeuler/pcre2:{Tag} pcre2-config --cflags --libs8
	```

- Match numbers in the standard input with `pcre2grep`

	```bash
	echo 'abc 123 def 456' | docker run --rm -i openeuler/pcre2:{Tag} pcre2grep -o '[0-9]+'
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-pcre2 openeuler/pcre2:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-pcre2
	```

- To get an interactive shell

	```bash
	docker exec -it my-pcre2 bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
