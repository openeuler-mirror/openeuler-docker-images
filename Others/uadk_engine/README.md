# Quick reference

- The official uadk_engine docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).
# uadk_engine | openEuler
OpenSSL engine for uadk.

uadk_engine provides an OpenSSL engine for UADK (User Space Accelerator Development Kit) and an OpenSSL 3.0 provider that offloads cryptographic operations to UADK devices with software fallback.

Learn more on [GitHub - Linaro/uadk_engine: OpenSSL engine for uadk.](https://github.com/Linaro/uadk_engine).

# Supported tags and respective Dockerfile links
The tag of each uadk_engine docker image is consist of the version of uadk_engine and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.9-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/uadk_engine/1.9/24.03-lts-sp4/Dockerfile) | uadk_engine 1.9 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/uadk_engine` image from docker

	```bash
	docker pull openeuler/uadk_engine:{Tag}
	```

- Start a uadk_engine container

	```bash
	docker run -it --rm --name my-uadk_engine openeuler/uadk_engine:{Tag} /bin/bash
	```

- List digest algorithms provided by the uadk provider

	```bash
	openssl list -provider /usr/lib64/ossl-modules/uadk_provider.so -digest-algorithms
	```

- Run an MD5 speed test with the uadk provider and the default provider

	```bash
	openssl speed -provider /usr/lib64/ossl-modules/uadk_provider.so -provider default -evp md5
	```

- View container running logs

	```bash
	docker logs -f my-uadk_engine
	```

- To get an interactive shell of a running container

	```bash
	docker exec -it my-uadk_engine /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).