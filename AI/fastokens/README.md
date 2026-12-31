# Quick reference

- The official fastokens docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community)

# fastokens | openEuler

Current fastokens docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

fastokens is a fast [BPE](https://en.wikipedia.org/wiki/Byte_pair_encoding) tokenizer for use with popular open-weight LLMs, built on top of a high-performance Rust backend. It loads both the HuggingFace `tokenizer.json` format and [tiktoken](https://github.com/openai/tiktoken) model files.

# Supported tags and respective Dockerfile links

The tag of each fastokens docker image is consist of the version of fastokens and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
|[0.3.7-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/fastokens/0.3.7/24.03-lts-sp4/Dockerfile)| fastokens 0.3.7 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[0.3.7-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/fastokens/0.3.7/24.03-lts-sp5/Dockerfile)| fastokens 0.3.7 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/fastokens` image from docker

	```bash
	docker pull openeuler/fastokens:{Tag}
	```

- Start a container

	```bash
	docker run -d --name my-fastokens openeuler/fastokens:{Tag} sleep infinity
	```

- View container running logs

	```bash
	docker logs -f my-fastokens
	```

- To get an interactive shell

	```bash
	docker exec -it my-fastokens /bin/bash
	```

Verify the installation inside the container:

	```bash
	python3 -c "import importlib.metadata as m; import fastokens; print(m.version('fastokens')); print(fastokens.Tokenizer)"
	```

Standalone usage from the upstream documentation:

	```bash
	python3 -c "from fastokens._native import Tokenizer; tokenizer = Tokenizer.from_model('deepseek-ai/DeepSeek-V3.2'); print(tokenizer.encode('A very long prompt that is now lightning fast.').ids)"
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
