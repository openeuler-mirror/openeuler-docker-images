# Quick reference

- The official Gigatoken docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community)

# Gigatoken | openEuler

Current Gigatoken docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Gigatoken is the fastest tokenizer for language modeling. It supports a wide range of CPU hardware, and nearly all commonly used tokenizers. ~1000x faster than HuggingFace's tokenizers, drop-in replacement.

This image builds Gigatoken from source at commit `a001507` on openEuler 24.03-LTS-SP4.

Learn more on [GitHub - marcelroed/gigatoken: Language model tokenization at GB/s](https://github.com/marcelroed/gigatoken).

# Supported tags and respective Dockerfile links

The tag of each Gigatoken docker image consists of the source version and the openEuler version. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
|[a001507-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/gigatoken/a001507/24.03-lts-sp4/Dockerfile)| Gigatoken a001507 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

- Pull the `openeuler/gigatoken` image from Docker Hub

	```bash
	docker pull openeuler/gigatoken:{Tag}
	```

- Start a Gigatoken container

	```bash
	docker run \
		--name my-gigatoken \
		-itd openeuler/gigatoken:{Tag} bash
	```

- Run the upstream smoke test inside the container

	```bash
	docker exec -it my-gigatoken python3 -c 'import gigatoken; tokens = list(gigatoken.pretokenizer(b"Hello, world!")); assert b"".join(tokens) == b"Hello, world!", tokens'
	```

- View container running logs

	```bash
	docker logs -f my-gigatoken
	```

- Get an interactive shell

	```bash
	docker exec -it my-gigatoken /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
