# Quick reference

- The official OP-TEE Trusted OS docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# optee_os | openEuler
Current OP-TEE OS docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

This git contains source code for the secure side implementation of OP-TEE project.

All official OP-TEE documentation has moved to http://optee.readthedocs.io.

Learn more about OP-TEE on [OP-TEE Documentation — OP-TEE documentation documentation](https://optee.readthedocs.io/en/latest/).

# Supported tags and respective Dockerfile links
The tag of each `optee_os` docker image is consist of the version of `optee_os` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[4.11.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/optee_os/4.11.0/24.03-lts-sp4/Dockerfile) | optee_os 4.11.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/optee_os` image from docker

	```bash
	docker pull openeuler/optee_os:{Tag}
	```

- Start an OP-TEE OS container instance

	```bash
	docker run -it --rm openeuler/optee_os:{Tag}
	```

- The source tree is located in `/opt/optee_os`. Build OP-TEE OS for the QEMU Armv8-A platform inside the container

	```bash
	cd /opt/optee_os
	make -j$(nproc) PLATFORM=vexpress-qemu_armv8a CFG_USER_TA_TARGETS=ta_arm64
	```

	The build outputs are written to `/opt/optee_os/out/arm-plat-vexpress/core/`, including `tee.elf` and `tee.bin`.

- View container logs

	```bash
	docker run -dit --name optee_os openeuler/optee_os:{Tag}
	docker logs optee_os
	```

- Execute commands in a running container

	```bash
	docker exec -it optee_os bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
