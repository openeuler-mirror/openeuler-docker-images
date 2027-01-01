# Quick reference

- The official OpenHands docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# OpenHands | openEuler
Current OpenHands docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

OpenHands is an open source platform for software engineering agents. It gives developers a GUI, CLI, SDK, and enterprise control plane for running coding agents across real engineering workflows.

Learn more on [OpenHands | Open Source AI Coding Agent Platform](https://openhands.dev).

# Supported tags and respective Dockerfile links
The tag of each `openhands` docker image is consist of the version of `openhands` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
|[1.57.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openhands/1.57.0/24.03-lts-sp4/Dockerfile) | OpenHands 1.57.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.58.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openhands/1.58.0/24.03-lts-sp4/Dockerfile) | OpenHands 1.58.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.59.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openhands/1.59.0/24.03-lts-sp4/Dockerfile) | OpenHands 1.59.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.60.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openhands/1.60.0/24.03-lts-sp4/Dockerfile) | OpenHands 1.60.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.59.0-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openhands/1.59.0/22.03-lts-sp4/Dockerfile) | OpenHands 1.59.0 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[1.60.0-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openhands/1.60.0/22.03-lts-sp4/Dockerfile) | OpenHands 1.60.0 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[1.59.0-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openhands/1.59.0/24.03-lts-sp3/Dockerfile) | OpenHands 1.59.0 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[1.60.0-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openhands/1.60.0/24.03-lts-sp3/Dockerfile) | OpenHands 1.60.0 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[1.59.0-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openhands/1.59.0/24.03-lts-sp1/Dockerfile) | OpenHands 1.59.0 on openEuler 24.03-LTS-SP1 | amd64, arm64 |
|[1.60.0-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openhands/1.60.0/24.03-lts-sp1/Dockerfile) | OpenHands 1.60.0 on openEuler 24.03-LTS-SP1 | amd64, arm64 |
|[1.60.0-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openhands/1.60.0/24.03-lts-sp5/Dockerfile) | OpenHands 1.60.0 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/openhands` image from docker

	```bash
	docker pull openeuler/openhands:{Tag}
	```

- Start an OpenHands instance

	```bash
	mkdir -p ~/projects
	docker run -itd --name my-openhands \
		-p 127.0.0.1:8000:8000 \
		-e AGENT_CANVAS_ALLOW_LAN_SESSION_KEY=true \
		-v openhands-data:/home/openhands/.openhands \
		-v ~/projects:/projects \
		openeuler/openhands:{Tag}
	```

	The image serves Agent Canvas at `http://localhost:8000/canvas`.

- Container startup options

	| Option | Description |
	|--|--|
	| `--name my-openhands` | Names the container `my-openhands`. |
	| `-p 127.0.0.1:8000:8000` | Publishes port 8000 of the container to port 8000 on host loopback, which is the unified Agent Canvas port. |
	| `-e AGENT_CANVAS_ALLOW_LAN_SESSION_KEY=true` | Embeds the session API key in the frontend; keep this paired with a host port restricted to localhost. |
	| `-v openhands-data:/home/openhands/.openhands` | Persists settings, secrets, conversations, and automation data in the named volume `openhands-data`. |
	| `-v ~/projects:/projects` | Mounts the host project directory into the container workspace at `/projects`. |
	| `-itd` | Starts the container in interactive mode in the background. |
	| `openeuler/openhands:{Tag}` | Specifies the Docker image to run, replace `{Tag}` with the specific version or tag of the `openeuler/openhands` image you want to use. |

- View container running logs

	```bash
	docker logs -f my-openhands
	```

- To get an interactive shell

	```bash
	docker exec -it my-openhands /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
