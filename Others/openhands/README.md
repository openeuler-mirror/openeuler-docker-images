# Quick reference

- The official OpenHands docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# OpenHands | openEuler
OpenHands Agent Canvas turns your coding agents into a self-hosted, always-on engineering team. It's a developer control center for starting conversations and automating everyday tasks — like generating reports that publish to Slack or automatically decomposing GitHub issues into tasks.

Learn more on [OpenHands | Open Source AI Coding Agent Platform](https://openhands.dev/).

# Supported tags and respective Dockerfile links
The tag of each `openhands` docker image is consist of the version of `openhands` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.57.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/openhands/1.57.0/24.03-lts-sp4/Dockerfile)| OpenHands 1.57.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- **Pull the image**

	```bash
	docker pull openeuler/openhands:{Tag}
	```

- **Start Agent Canvas**

	Prepare a workspace and start the container:

	```bash
	export PROJECTS_PATH="$HOME/projects"
	mkdir -p "$PROJECTS_PATH"
	docker run -d --name my-openhands \
	  -p 127.0.0.1:8000:8000 \
	  -e AGENT_CANVAS_ALLOW_LAN_SESSION_KEY=true \
	  -v openhands-state:/home/openhands/.openhands \
	  -v "${PROJECTS_PATH}:/projects" \
	  openeuler/openhands:{Tag}
	```

	When the container logs report `All services started`, OpenHands is ready. Open [http://localhost:8000/canvas](http://localhost:8000/canvas).

- **Check the logs**

	```bash
	docker logs -f my-openhands
	```

- **Run a command in the container**

	```bash
	docker exec -it my-openhands /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
