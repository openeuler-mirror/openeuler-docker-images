# Quick reference

- The official Deep Agents docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# deepagents | openEuler
Current Deep Agents docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Deep Agents is an open source agent harness — an opinionated agent that runs out of the box. Extend, override, or replace any piece.

# Supported tags and respective Dockerfile links
The tag of each deepagents docker image is consist of the version of deepagents and the version of basic image. The details are as follows
| Tags | Currently | Architectures |
|--|--|--|
|[0.7.53-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.53/24.03-lts-sp4/Dockerfile)| deepagents 0.7.53 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[0.7.54-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.54/24.03-lts-sp4/Dockerfile)| deepagents 0.7.54 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[0.7.55-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.55/24.03-lts-sp4/Dockerfile)| deepagents 0.7.55 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[0.7.56-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.56/24.03-lts-sp4/Dockerfile)| deepagents 0.7.56 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[0.7.57-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.57/24.03-lts-sp1/Dockerfile)| deepagents 0.7.57 on openEuler 24.03-LTS-SP1 | amd64, arm64 |
|[0.7.58-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.58/24.03-lts-sp1/Dockerfile)| deepagents 0.7.58 on openEuler 24.03-LTS-SP1 | amd64, arm64 |
|[0.7.57-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.57/24.03-lts-sp4/Dockerfile)| deepagents 0.7.57 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[0.7.58-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.58/24.03-lts-sp4/Dockerfile)| deepagents 0.7.58 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[0.7.56-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.56/24.03-lts-sp3/Dockerfile)| deepagents 0.7.56 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[0.7.57-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.57/24.03-lts-sp3/Dockerfile)| deepagents 0.7.57 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[0.7.58-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.58/24.03-lts-sp3/Dockerfile)| deepagents 0.7.58 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[0.7.56-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.56/22.03-lts-sp4/Dockerfile)| deepagents 0.7.56 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[0.7.57-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.57/22.03-lts-sp4/Dockerfile)| deepagents 0.7.57 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[0.7.58-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.58/22.03-lts-sp4/Dockerfile)| deepagents 0.7.58 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[0.7.58-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/deepagents/0.7.58/24.03-lts-sp5/Dockerfile)| deepagents 0.7.58 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/deepagents` image from docker

	```bash
	docker pull openeuler/deepagents:{Tag}
	```

- Start a deepagents container

	```bash
	docker run -itd --name my-deepagents openeuler/deepagents:{Tag}
	```

- View container running logs

	```bash
	docker logs -f my-deepagents
	```

- To get an interactive shell

	```bash
	docker exec -it my-deepagents /bin/bash
	```

- Verify the installed package

	```bash
	docker exec -it my-deepagents python3 -c "import deepagents"
	```

# Learn more on [Deep Agents overview - Docs by LangChain](https://docs.langchain.com/oss/python/deepagents/overview)

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
