# Quick reference

- The official Deep Agents docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# deepagents | openEuler
Current Deep Agents docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Deep Agents is an open source agent harness — an opinionated agent that runs out of the box. Extend, override, or replace any piece.

Learn more on [Deep Agents overview - Docs by LangChain](https://docs.langchain.com/oss/python/deepagents/overview).

# Supported tags and respective Dockerfile links
The tag of each `deepagents` docker image is consist of the version of `Deep Agents` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[0.7.54-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/deepagents/0.7.54/24.03-lts-sp4/Dockerfile) | Deep Agents 0.7.54 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/deepagents` image from docker

	```bash
	docker pull openeuler/deepagents:{Tag}
	```

- Verify the installed Deep Agents version

	```bash
	docker run --rm openeuler/deepagents:{Tag} python3 -c "from importlib.metadata import version; print(version('deepagents'))"
	```

- Start a long-running container for development

	```bash
	docker run -d --name my-deepagents -v "$PWD":/workspace openeuler/deepagents:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-deepagents
	```

- To get an interactive shell

	```bash
	docker exec -it my-deepagents bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
