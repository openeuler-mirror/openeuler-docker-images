# Quick reference

- The official AX (Agent Executor) docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community)

# AX | openEuler

Current AX docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

[AX](https://github.com/google/ax) is a highly efficient, declarative orchestrator to run millions of autonomous agent workloads in a cluster. It runs on top of [Agent Substrate](https://github.com/agent-substrate/substrate) for sandboxed execution and is built to run millions of tasks per cluster. If you have used Kubernetes, `ax` will feel similar.

This image packages the `ax-server` control plane and the `ax` CLI, both built from the pinned v0.4.0 source tag. `ax-server` serves the HTTP/gRPC API on port `8080`, exposes Prometheus metrics on port `9090`, and reports readiness on `/healthz`; it requires an external PostgreSQL store and Agent Substrate deployment.

Learn more on [AX](https://agentexecutor.io).

# Supported tags and respective Dockerfile links

The tag of each AX docker image consists of the version of AX and the version of the basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
| [0.4.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/ax/0.4.0/24.03-lts-sp4/Dockerfile) | AX 0.4.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
| [0.4.0-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/ax/0.4.0/24.03-lts-sp5/Dockerfile) | AX 0.4.0 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/ax` image from docker

	```bash
	docker pull openeuler/ax:{Tag}
	```

- Run the `ax` CLI

	```bash
	docker run --rm --entrypoint ax openeuler/ax:{Tag} version
	```

- Start `ax-server`

	`ax-server` needs an external PostgreSQL store and Agent Substrate control plane; replace the store URL and Substrate endpoints with your own.

	```bash
	docker run -d --name my-ax -p 8080:8080 -p 9090:9090 \
	  --entrypoint ax-server openeuler/ax:{Tag} \
	  --addr=:8080 \
	  --store=postgres://ax@localhost:5432/ax?sslmode=disable \
	  --substrate-endpoint=api.ate-system.svc.cluster.local:443 \
	  --substrate-authority=api.ate-system.svc \
	  --router-url=https://atenet-router.ate-system.svc.cluster.local:443 \
	  --runner-volume-image=ghcr.io/google/ax/ax-runner-volume@sha256:b9c3410f6a99bbf436b49af0912c84b00671c91f97a31d7356efc635343ed3ff
	```

	The API is served at `http://localhost:8080`, the health endpoint is available at `http://localhost:8080/healthz`, and Prometheus metrics are available at `http://localhost:9090/metrics`.

- View container logs

	```bash
	docker logs -f my-ax
	```

- Open an interactive shell

	```bash
	docker exec -it my-ax /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
