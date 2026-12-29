# Quick reference

- The official substrate docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# substrate | openEuler
Current substrate docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Agent Substrate is a security-hardened, zero-trust runtime for sandboxed agents, engineered to safely run millions of agents and tools with 10x higher density than standard containers.

The `kubectl-ate` CLI is a Kubernetes-native CLI plugin for managing Substrate Actor and Worker lifecycles.

Learn more on [Agent Substrate](https://ate.dev).

# Supported tags and respective Dockerfile links
The tag of each `substrate` docker image is consist of the version of `substrate` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.1.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/substrate/1.1.0/24.03-lts-sp4/Dockerfile) | substrate 1.1.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/substrate` image from docker

	```bash
	docker pull openeuler/substrate:{Tag}
	```

- Print the installed `kubectl-ate` version

	```bash
	docker run --rm openeuler/substrate:{Tag} kubectl-ate --version
	```

- Run `kubectl-ate` against a cluster using the local kubeconfig

	```bash
	docker run --rm -v "$HOME/.kube":/root/.kube openeuler/substrate:{Tag} \
		kubectl-ate get actors --atespace <atespace>
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-substrate openeuler/substrate:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-substrate
	```

- To get an interactive shell

	```bash
	docker exec -it my-substrate bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
