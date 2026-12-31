# Quick reference

- The official CubeSandbox docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).
# cubesandbox | openEuler
Current CubeSandbox docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Cube Sandbox is a high-performance, out-of-the-box secure sandbox service built on RustVMM and KVM. It supports both single-node deployment and easy scaling to multi-node clusters. It is compatible with the E2B SDK and can create a hardware-isolated, fully serviceable sandbox in under 60ms with less than 5MB of memory overhead.

This image packages the CubeAPI component, the high-concurrency REST API gateway written in Rust and compatible with E2B.

Learn more on [CubeSandbox](https://cubesandbox.com).

# Supported tags and respective Dockerfile links
The tag of each `cubesandbox` docker image is consist of the version of `cubesandbox` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[20261216.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/cubesandbox/20261216.1/24.03-lts-sp4/Dockerfile) | cubesandbox 20261216.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[20261216.1-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/cubesandbox/20261216.1/24.03-lts-sp5/Dockerfile) | cubesandbox 20261216.1 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/cubesandbox` image from docker

	```bash
	docker pull openeuler/cubesandbox:{Tag}
	```

- Start the CubeAPI server

	```bash
	docker run -itd --name my-cubesandbox -p 3000:3000 -e CUBE_MASTER_ADDR=http://cubemaster:8089 openeuler/cubesandbox:{Tag}
	```

	The server listens on port `3000`. Set `CUBE_MASTER_ADDR` to the address of the CubeMaster service. The health endpoint is available at `http://localhost:3000/health`.

- View container logs

	```bash
	docker logs -f my-cubesandbox
	```

- Open an interactive shell

	```bash
	docker exec -it my-cubesandbox /bin/bash
	```

- Show the CubeAPI help

	```bash
	docker run --rm openeuler/cubesandbox:{Tag} --help
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
