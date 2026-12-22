# Quick reference

- The Valkey docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Valkey | openEuler
Current Valkey docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Valkey is a high-performance data structure server that primarily serves key/value workloads. It supports a wide range of native structures and an extensible plugin system for adding new data structures and access patterns.

Learn more on [Valkey](https://valkey.io/).

# Supported tags and respective Dockerfile links
The tag of each `valkey` docker image is consist of the version of `valkey` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[9.2.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Database/valkey/9.2.2/24.03-lts-sp4/Dockerfile) | valkey 9.2.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/valkey` image from docker

	```bash
	docker pull openeuler/valkey:{Tag}
	```

- Run the valkey instance

	```bash
	docker run -d --name my-valkey -p 6379:6379 openeuler/valkey:{Tag}
	```

- Run with persistent storage

	As follows, this will create a docker volume and start a valkey container with the volume mounted on the data directory.
	```bash
	docker volume create valkey_data
	docker run -d --name my-valkey -p 6379:6379 --volume valkey_data:/data openeuler/valkey:{Tag}
	```

- Connect to the valkey instance

	```bash
	valkey-cli -h 127.0.0.1 -p 6379
	```

- View container running logs

	```bash
	docker logs -f my-valkey
	```

- To get an interactive shell

	```bash
	docker exec -it my-valkey /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
