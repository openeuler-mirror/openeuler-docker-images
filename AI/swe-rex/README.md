# Quick reference

- The official SWE-ReX docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# SWE-ReX | openEuler

SWE-ReX is a runtime interface for interacting with sandboxed shell environments, allowing you to effortlessly let your AI agent run *any command* on *any environment*.

Whether commands are executed locally or remotely in Docker containers, AWS remote machines, Modal, or something else, your agent code remains the same.
Running 100 agents in parallel? No problem either!

Learn more on [SWE-ReX - SWE-ReX documentation](https://swe-rex.com/latest/).

# Supported tags and respective Dockerfile links

| Tags | Currently | Architectures |
|--|--|--|
| [1.4.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/swe-rex/1.4.0/24.03-lts-sp4/Dockerfile) | SWE-ReX 1.4.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
| [1.4.0-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/swe-rex/1.4.0/24.03-lts-sp5/Dockerfile) | SWE-ReX 1.4.0 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

- Pull the `openeuler/swe-rex` image from Docker:

	```bash
	docker pull openeuler/swe-rex:{Tag}
	```

- Start a SWE-ReX remote runtime server:

	```bash
	docker run -d --name swe-rex -p 8000:8000 openeuler/swe-rex:{Tag} swerex-remote --host 0.0.0.0 --port 8000 --auth-token <token>
	```

- View container running logs:

	```bash
	docker logs -f swe-rex
	```

- Get an interactive shell:

	```bash
	docker exec -it swe-rex /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
