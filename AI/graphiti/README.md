# Quick reference

- The official Graphiti MCP Server docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# graphiti | openEuler

Graphiti is a framework for building and querying temporally-aware knowledge graphs, specifically tailored for AI agents operating in dynamic environments. Unlike traditional retrieval-augmented generation (RAG) methods, Graphiti continuously integrates user interactions, structured and unstructured enterprise data, and external information into a coherent, queryable graph. The framework supports incremental data updates, efficient retrieval, and precise historical queries without requiring complete graph recomputation, making it suitable for developing interactive, context-aware AI applications.

This image provides the experimental Model Context Protocol (MCP) server implementation for Graphiti. The MCP server exposes Graphiti's key functionality through the MCP protocol, allowing AI assistants to interact with Graphiti's knowledge graph capabilities.

# Supported tags and respective Dockerfile links

| Tags | Currently | Architectures |
|--|--|--|
| [1.1.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/graphiti/1.1.5/24.03-lts-sp4/Dockerfile) | graphiti 1.1.5 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
| [2.0.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/graphiti/2.0.0/24.03-lts-sp4/Dockerfile) | graphiti 2.0.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/graphiti` image from docker

	```bash
	docker pull openeuler/graphiti:{Tag}
	```

- Start a graphiti MCP server instance. The server listens on port 8000, exposes the MCP endpoint at `http://localhost:8000/mcp/`, and connects to an external FalkorDB or Neo4j database.

	```bash
	docker run -d --name my-graphiti -p 8000:8000 \
	  -e OPENAI_API_KEY=your_openai_api_key \
	  -e FALKORDB_URI=redis://your-falkordb-host:6379 \
	  openeuler/graphiti:{Tag}
	```

- View container running logs

	```bash
	docker logs -f my-graphiti
	```

- To get an interactive shell

	```bash
	docker exec -it my-graphiti /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
