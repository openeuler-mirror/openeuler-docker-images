# Quick reference

- The official Chromium docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Chromium | openEuler

Current Chromium docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Chromium is an open-source browser project that aims to build a safer, faster, and more stable way for all users to experience the web.

This image packages the official prebuilt Chrome for Testing Linux build and exposes the `chromium` command.

Learn more on [Chromium](https://www.chromium.org/).

# Supported tags and respective Dockerfile links

The tag of each `chromium` docker image is consist of the version of `chromium` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[162.0.8224.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/chromium/162.0.8224.1/24.03-lts-sp4/Dockerfile) | chromium 162.0.8224.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/chromium` image from docker

	```bash
	docker pull openeuler/chromium:{Tag}
	```

- Display the Chromium version

	```bash
	docker run --rm openeuler/chromium:{Tag} chromium --version
	```

- Run Chromium in headless mode with remote debugging

	```bash
	docker run --rm openeuler/chromium:{Tag} chromium --headless --no-sandbox --remote-debugging-port=9222 https://chromium.org/
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-chromium openeuler/chromium:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-chromium
	```

- To get an interactive shell

	```bash
	docker exec -it my-chromium bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
