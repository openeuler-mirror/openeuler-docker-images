# Quick reference

- The official MemOS docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# MemOS | openEuler

Current MemOS docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

[MemOS](https://github.com/MemTensor/MemOS) is a Memory Operating System for LLMs and AI agents that unifies store / retrieve / manage for long-term memory, enabling context-aware and personalized interactions with KB, multi-modal, tool memory, and enterprise-grade optimizations built in.

This image packages the MemOS 2.0.36 REST API server (`memos.api.server_api:app`). The server listens on port `8000` and requires external Neo4j and Qdrant services together with an OpenAI-compatible LLM and embedding endpoint.

Learn more on [MemOS | AI Memory Operating System by MemTensor](https://memos.openmem.net/) and the [MemOS Docs | Quickstart, API Reference, and Self-Hosting by MemTensor](https://memos-docs.openmem.net/home/overview/).

# Supported tags and respective Dockerfile links

The tag of each `memos` docker image is consist of the version of `memos` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
| [2.0.36-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/memos/2.0.36/24.03-lts-sp4/Dockerfile) | MemOS 2.0.36 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
| [2.0.36-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/memos/2.0.36/24.03-lts-sp5/Dockerfile) | MemOS 2.0.36 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

Prepare a `.env` file from `docker/.env.example` in the MemOS source tree and fill in the Neo4j, Qdrant, LLM, and embedder settings, for example `NEO4J_URI`, `QDRANT_HOST`, `QDRANT_PORT`, `OPENAI_API_KEY`, `OPENAI_API_BASE`, `MOS_EMBEDDER_API_KEY`, and `MOS_EMBEDDER_API_BASE`.

- Pull the `openeuler/memos` image from docker

	```bash
	docker pull openeuler/memos:{Tag}
	```

- Start the MemOS REST API server

	```bash
	docker run -d --name my-memos -p 8000:8000 --env-file .env openeuler/memos:{Tag}
	```

	The API is served at `http://localhost:8000`, the interactive API documentation is available at `http://localhost:8000/docs`, and the health endpoint is available at `http://localhost:8000/health`.

- View container logs

	```bash
	docker logs -f my-memos
	```

- Open an interactive shell

	```bash
	docker exec -it my-memos /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
