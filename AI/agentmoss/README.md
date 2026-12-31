# Quick reference

- The official AgentMoss docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# AgentMoss | openEuler

Current AgentMoss docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

[AgentMoss](https://github.com/kunpengcompute/AgentMoss) is a multi-layer security analysis engine for AI agents. It inspects commands, file operations, and scripts before tools execute them and returns `Allow` or `Deny` with a reason. The HTTP server exposes `/api/v1/health`, `/api/v1/analyze`, `/api/v1/review`, `/metrics`, and `/console/` on port `9090`.

This image installs AgentMoss 0.8.0 and starts the HTTP server on port `9090`. By default `AGENT_MOSS_DISABLE_LLM=1` enables local rule analysis without a model key. On first start the service generates an access token at `/home/agentmoss/.config/agentmoss/auth_token`.

# Supported tags and respective Dockerfile links

The tag of each `agentmoss` docker image is consist of the version of `agentmoss` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
| [0.8.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/agentmoss/0.8.0/24.03-lts-sp4/Dockerfile) | AgentMoss 0.8.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
| [1.0.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/agentmoss/1.0.0/24.03-lts-sp4/Dockerfile) | AgentMoss 1.0.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
| [0.8.0-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/agentmoss/0.8.0/24.03-lts-sp5/Dockerfile) | AgentMoss 0.8.0 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/agentmoss` image from docker

	```bash
	docker pull openeuler/agentmoss:{Tag}
	```

- Start the AgentMoss HTTP server

	```bash
	docker run -d --name my-agentmoss -p 9090:9090 \
	  -v agentmoss-data:/home/agentmoss/.config/agentmoss \
	  openeuler/agentmoss:{Tag}
	```

	The HTTP API is served at `http://localhost:9090`, the health endpoint is available at `http://localhost:9090/api/v1/health`, and the console is available at `http://localhost:9090/console/`.

	To enable L3 model analysis, set `AGENT_MOSS_DISABLE_LLM=0` and provide `AGENT_MOSS_LLM_BASE_URL`, `AGENT_MOSS_LLM_MODEL`, and `AGENT_MOSS_LLM_API_KEY`.

- View container logs

	```bash
	docker logs -f my-agentmoss
	```

- Open an interactive shell

	```bash
	docker exec -it my-agentmoss /bin/bash
	```

- Read the generated access token

	```bash
	docker exec my-agentmoss cat /home/agentmoss/.config/agentmoss/auth_token
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
