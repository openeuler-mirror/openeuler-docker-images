# Quick reference

- The official JoySafety docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# JoySafety | openEuler

Current JoySafety docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

JoySafety is a large language model security framework open-sourced by JD.com. The framework is widely used within JD.com and covers scenarios such as AI shopping guides, logistics customer service, sales assistants, medical consultation, merchant workbenches, legal consultation, and security Q&A. It supports hundreds of millions of daily calls and a 95%+ attack interception rate, and is committed to providing enterprises with a mature, reliable, and free LLM security protection solution.

This image packages the JoySafety `safety-api` service (`LlmSecDefenseApi.jar`), which provides the unified external defense API on port `8007`. The service loads dynamic configuration from `safety-admin` and uses Redis, as described in the upstream `example/safety-api/conf/application_example.properties` configuration. The health endpoint is available at `/basic/healthcheck`.

Learn more on [JoySafety](https://github.com/JoySafety/JoySafety).

# Supported tags and respective Dockerfile links

The tag of each `joysafety` docker image is consist of the version of `joysafety` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
| [0.0.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/joysafety/0.0.1/24.03-lts-sp4/Dockerfile) | JoySafety 0.0.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
| [0.0.1-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/joysafety/0.0.1/24.03-lts-sp5/Dockerfile) | JoySafety 0.0.1 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/joysafety` image from docker

	```bash
	docker pull openeuler/joysafety:{Tag}
	```

- Start the JoySafety API service

	```bash
	docker run -d --name my-joysafety -p 8007:8007 openeuler/joysafety:{Tag}
	```

	The service listens on port `8007` and the health endpoint is available at `http://localhost:8007/basic/healthcheck`. By default the image uses the upstream example configuration at `/work/conf/application.properties`, which expects the external `safety-admin` and `safety-redis` services; mount a custom configuration directory to `/work/conf` when connecting to different endpoints.

- View container logs

	```bash
	docker logs -f my-joysafety
	```

- Open an interactive shell

	```bash
	docker exec -it my-joysafety /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
