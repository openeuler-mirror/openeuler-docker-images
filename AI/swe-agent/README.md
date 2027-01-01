# Quick reference

- The official SWE-agent docker image.

- Maintained by: [openEuler infrastructure SIG](https://gitcode.com/openeuler/infrastructure).

- Where to get help: [openEuler infrastructure SIG](https://gitcode.com/openeuler/infrastructure), [openEuler](https://gitcode.com/openeuler/community).

# SWE-agent | openEuler
SWE-agent enables your language model of choice (e.g. GPT-4o or Claude Sonnet 3.7) to autonomously use tools to fix issues in real GitHub repositories, find cybersecurity vulnerabilities, or perform any custom task.

# Supported tags and respective Dockerfile links
The tag of each swe-agent docker image is consist of the version of swe-agent and the version of basic image. The details are as follows
| Tags | Currently | Architectures|
|--|--|--|
|[1.1.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/swe-agent/1.1.0/24.03-lts-sp4/Dockerfile) | SWE-agent 1.1.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.1.0-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/swe-agent/1.1.0/24.03-lts-sp5/Dockerfile) | SWE-agent 1.1.0 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/swe-agent` image from docker

	```bash
	docker pull openeuler/swe-agent:{Tag}
	```

- Show the available commands of SWE-agent

	```bash
	docker run --rm openeuler/swe-agent:{Tag} --help
	```

- Run SWE-agent on a single GitHub issue

	```bash
	docker run --rm -it \
		-e ANTHROPIC_API_KEY=${ANTHROPIC_API_KEY} \
		-v /var/run/docker.sock:/var/run/docker.sock \
		openeuler/swe-agent:{Tag} run \
		--agent.model.name=claude-3-7-sonnet-latest \
		--agent.model.per_instance_cost_limit=2.00 \
		--env.repo.github_url=https://github.com/SWE-agent/test-repo \
		--problem_statement.github_url=https://github.com/SWE-agent/test-repo/issues/1
	```

- Start the SWE-agent API server in the background and view container logs

	```bash
	docker run -d --name my-swe-agent openeuler/swe-agent:{Tag} run-api
	docker logs -f my-swe-agent
	```

- To get an interactive shell

	```bash
	docker exec -it my-swe-agent /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
