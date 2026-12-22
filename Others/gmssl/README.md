# Quick reference

- The official GmSSL docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# GmSSL | openEuler
Current GmSSL docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

GmSSL is an open source cryptographic library developed by Peking University. It provides comprehensive support for Chinese commercial cryptographic algorithms, standards and secure communication protocols, including SM2, SM3, SM4, SM9, ZUC, TLCP and TLS 1.3, and ships with command line tools and programming interfaces.

Learn more on [The GmSSL Project](http://gmssl.org/).

# Supported tags and respective Dockerfile links
The tag of each `gmssl` docker image is consist of the version of `gmssl` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [3.2.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gmssl/3.2.0/24.03-lts-sp4/Dockerfile) | GmSSL 3.2.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/gmssl` image from docker

	```bash
	docker pull openeuler/gmssl:{Tag}
	```

- Check the installed GmSSL version

	```bash
	docker run --rm openeuler/gmssl:{Tag} gmssl version
	```

- Compute the SM3 digest of a string

	```bash
	docker run --rm openeuler/gmssl:{Tag} gmssl sm3 -in_str abc
	```

- Encrypt and decrypt data with SM4-CBC

	```bash
	docker run --rm openeuler/gmssl:{Tag} sh -c 'echo -n hello | gmssl sm4_cbc -encrypt -key 11223344556677881122334455667788 -iv 11223344556677881122334455667788 | gmssl sm4_cbc -decrypt -key 11223344556677881122334455667788 -iv 11223344556677881122334455667788'
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-gmssl openeuler/gmssl:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-gmssl
	```

- To get an interactive shell

	```bash
	docker exec -it my-gmssl bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
