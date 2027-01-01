# Quick reference

- The official OpenSandbox docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# opensandbox | openEuler
Current opensandbox docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

OpenSandbox gives AI applications isolated environments to execute code, run commands, manage files, and operate browsers or desktops. Start locally with Docker and deploy on Kubernetes through a unified sandbox API.

This image packages the OpenSandbox lifecycle server (`opensandbox-server`), which provides the REST API on port `8080`. The server reads its configuration from `/etc/opensandbox/config.toml` and stores metadata in `/var/lib/opensandbox`. Mount the host Docker socket so the server can create sandboxes through the Docker runtime.

Learn more on [Run AI agents on your own infrastructure | OpenSandbox](https://open-sandbox.ai/).

# Supported tags and respective Dockerfile links
The tag of each `opensandbox` docker image is consist of the version of `opensandbox` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.3.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/opensandbox/1.3.1/24.03-lts-sp4/Dockerfile)| OpenSandbox 1.3.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.3.2-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/opensandbox/1.3.2/24.03-lts-sp3/Dockerfile)| OpenSandbox 1.3.2 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[1.3.2-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/opensandbox/1.3.2/22.03-lts-sp4/Dockerfile)| OpenSandbox 1.3.2 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[1.3.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/opensandbox/1.3.2/24.03-lts-sp4/Dockerfile)| OpenSandbox 1.3.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.3.2-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/opensandbox/1.3.2/24.03-lts-sp1/Dockerfile)| OpenSandbox 1.3.2 on openEuler 24.03-LTS-SP1 | amd64, arm64 |
|[1.3.2-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/opensandbox/1.3.2/24.03-lts-sp5/Dockerfile)| OpenSandbox 1.3.2 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/opensandbox` image from docker

	```bash
	docker pull openeuler/opensandbox:{Tag}
	```

- Start an OpenSandbox server instance

	```bash
	docker run -d \
		--name my-opensandbox \
		-p 8080:8080 \
		-v /var/run/docker.sock:/var/run/docker.sock \
		-v opensandbox-data:/var/lib/opensandbox \
		-e OPENSANDBOX_INSECURE_SERVER=YES \
		openeuler/opensandbox:{Tag}
	```

	The API is served at `http://localhost:8080`, the interactive API documentation is available at `http://localhost:8080/docs`, and the health endpoint is available at `http://localhost:8080/health`. For authenticated deployments, replace `OPENSANDBOX_INSECURE_SERVER=YES` with `OPENSANDBOX_SERVER_API_KEY=<your-api-key>`.

- View container running logs

	```bash
	docker logs -f my-opensandbox
	```

- To get an interactive shell

	```bash
	docker exec -it my-opensandbox /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
