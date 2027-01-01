# Quick reference

- The official TencentDB Agent Memory docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# tencentdb-agent-memory | openEuler

MemoryCore is the **memory and metadata core** of TencentDB Agent Memory. It provides unified storage and APIs for three types of data:

- **Memory**: L0 conversations, L1 atomic memories, L2 scenarios, and L3 profiles.
- **Knowledge metadata**: identifiers, types, status, associations, and service locations for Wiki, Code Graph, and other knowledge sources.
- **Asset management metadata**: users, teams, Agents, tasks, Skills, knowledge assets, memberships, ownership, and access relationships.

MemoryCore runs independently and exposes these capabilities through an HTTP Gateway. OpenClaw, Hermes, and custom applications connect through lightweight adapters or SDKs. An Agent is a caller and a managed metadata entity; MemoryCore does not host, schedule, or execute the Agent itself.

Learn more on [TencentDB Agent Memory](https://tencentdb-agent-memory.com/).

# Supported tags and respective Dockerfile links

| Tags | Currently | Architectures |
|--|--|--|
|[2.0.4-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/tencentdb-agent-memory/2.0.4/24.03-lts-sp4/Dockerfile) | TencentDB Agent Memory 2.0.4 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[2.0.4-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/tencentdb-agent-memory/2.0.4/24.03-lts-sp5/Dockerfile) | TencentDB Agent Memory 2.0.4 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/tencentdb-agent-memory` image from docker

	```bash
	docker pull openeuler/tencentdb-agent-memory:{Tag}
	```

- Start the MemoryCore gateway container

	```bash
	docker run -d --name my-tencentdb-agent-memory \
	  -p 8420:8420 \
	  -e TDAI_LLM_API_KEY="your-api-key" \
	  -e TDAI_LLM_BASE_URL="https://api.openai.com/v1" \
	  -e TDAI_LLM_MODEL="gpt-4o-mini" \
	  -v memory-core-data:/data/tdai-memory \
	  openeuler/tencentdb-agent-memory:{Tag}
	```

	The Gateway listens on port `8420` and stores data under `/data/tdai-memory`. To mount a custom configuration file, place it at `/data/config/tdai-gateway.yaml`.

- Check the Gateway health endpoint

	```bash
	curl http://127.0.0.1:8420/health
	```

- View container running logs

	```bash
	docker logs -f my-tencentdb-agent-memory
	```

- Open an interactive shell

	```bash
	docker exec -it my-tencentdb-agent-memory /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
