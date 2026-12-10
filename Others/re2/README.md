# Quick reference

- The official RE2 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# RE2 | openEuler
Current RE2 docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

RE2 is an efficient, principled regular expression library that has been used in production at Google and many other places since 2006.

Learn more on [RE2 is a fast, safe, thread-friendly alternative to backtracking regular expression engines like those used in PCRE, Perl, and Python. It is a C++ library.](https://github.com/google/re2)

# Supported tags and respective Dockerfile links
The tag of each `re2` docker image is consist of the version of `re2` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2026.12.08-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/re2/2026.12.08/24.03-lts-sp4/Dockerfile) | RE2 2026.12.08 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/re2` image from docker

	```bash
	docker pull openeuler/re2:{Tag}
	```

- Check the installed RE2 library through pkg-config

	```bash
	docker run --rm openeuler/re2:{Tag} pkg-config --exists re2 && echo "re2 is installed"
	```

- Run with an interactive shell and compile a program against RE2

	```bash
	docker run -it --rm -v "$(pwd)":/work -w /work openeuler/re2:{Tag} bash
	```

	Inside the container, compile a C++ source file that includes `re2/re2.h` against the installed library and run it:

	```bash
	g++ -std=c++17 match.cc $(pkg-config --cflags --libs re2) -o match
	./match
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-re2 openeuler/re2:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-re2
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it my-re2 bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
