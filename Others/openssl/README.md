# Quick reference

- The official OpenSSL docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# OpenSSL | openEuler
Current OpenSSL docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

OpenSSL is a robust, commercial-grade, full-featured Open Source Toolkit for the Transport Layer Security (TLS, formerly SSL), Datagram TLS (DTLS), and QUIC protocols.

Learn more on [OpenSSL](https://www.openssl.org/).

# Supported tags and respective Dockerfile links
The tag of each `openssl` docker image is consist of the version of `openssl` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [4.1.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/openssl/4.1.1/24.03-lts-sp4/Dockerfile) | OpenSSL 4.1.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/openssl` image from docker

	```bash
	docker pull openeuler/openssl:{Tag}
	```

- Check the installed OpenSSL version

	```bash
	docker run --rm openeuler/openssl:{Tag} openssl version
	```

- Compute the SHA-256 digest of a string

	```bash
	docker run --rm openeuler/openssl:{Tag} sh -c 'echo -n "OpenSSL" | openssl dgst -sha256'
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/openssl:{Tag} bash
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-openssl openeuler/openssl:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-openssl
	```

- To get an interactive shell

	```bash
	docker exec -it my-openssl bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
