# Quick reference

- The official AgentENV (AENV) docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# agentenv | openEuler

AgentENV (AENV) is a platform for running agent environments at scale, powering agentic RL training for **Kimi K3**.

Read more on [AgentENV Documentation](https://kvcache-ai.github.io/AgentENV/v0.2.7/).

# Supported tags and respective Dockerfile links

The tag of each agentenv docker image is consist of the version of agentenv and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
|[0.2.7-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/agentenv/0.2.7/24.03-lts-sp4/Dockerfile) | AgentENV 0.2.7 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

AgentENV requires Linux kernel 6.8+ and `/dev/kvm` access on the host. Prepare the host with the upstream setup script before starting the container.

- Prepare the host

	```bash
	curl -fsSL https://raw.githubusercontent.com/kvcache-ai/AgentENV/v0.2.7/scripts/docker-setup.sh | sudo bash
	```

- Pull the `openeuler/agentenv` image from Docker

	```bash
	docker pull openeuler/agentenv:{Tag}
	```

- Start the AgentENV server

	```bash
	docker run -d \
	  --name aenv-server \
	  --device /dev/kvm --privileged -v /dev:/dev \
	  -p 8000:8000 \
	  openeuler/agentenv:{Tag}
	```

	The `--privileged` flag is required for Firecracker's network namespace operations (veth pairs, iptables). The server is accessible at `http://127.0.0.1:8000` once ready.

- Retrieve the generated API key

	```bash
	docker exec aenv-server cat /workspace/env/secrets/api-key
	```

- Verify the server

	```bash
	curl http://127.0.0.1:8000/health
	```

- View container logs

	```bash
	docker logs -f aenv-server
	```

- Open an interactive shell

	```bash
	docker exec -it aenv-server /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
