# Quick reference

- The official Tokenizers docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Tokenizers | openEuler

Current Tokenizers docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Provides an implementation of today's most used tokenizers, with a focus on performance and versatility.

- Train new vocabularies and tokenize, using today's most used tokenizers.
- Extremely fast (both training and tokenization), thanks to the Rust implementation. Takes less than 20 seconds to tokenize a GB of text on a server's CPU.
- Easy to use, but also extremely versatile.
- Designed for research and production.
- Normalization comes with alignments tracking. It's always possible to get the part of the original sentence that corresponds to a given token.
- Does all the pre-processing: Truncate, Pad, add the special tokens your model needs.

Learn more on [Hugging Face Tokenizers · Hugging Face](https://huggingface.co/docs/tokenizers/index).

# Supported tags and respective Dockerfile links

The tag of each Tokenizers docker image consists of the version of Tokenizers and the version of the basic image. The details are as follows.

| Tags | Currently | Architectures |
|--|--|--|
|[0.23.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/tokenizers/0.23.3/24.03-lts-sp4/Dockerfile)| tokenizers 0.23.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.0.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/tokenizers/1.0.1/24.03-lts-sp4/Dockerfile)| tokenizers 1.0.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.0.1-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/tokenizers/1.0.1/24.03-lts-sp5/Dockerfile)| tokenizers 1.0.1 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/tokenizers` image from docker

	```bash
	docker pull openeuler/tokenizers:{Tag}
	```

- Start a tokenizers container

	```bash
	docker run -d --name my-tokenizers openeuler/tokenizers:{Tag} sleep infinity
	```

- Verify tokenizers installation

	```bash
	docker run --rm openeuler/tokenizers:{Tag} python3 -c "import tokenizers; print(tokenizers.__version__)"
	```

- Use tokenizers in Python

	```bash
	docker exec -it my-tokenizers python3
	```

	```python
	from tokenizers import Tokenizer
	from tokenizers.models import BPE
	from tokenizers.pre_tokenizers import Whitespace

	tokenizer = Tokenizer(BPE())
	tokenizer.pre_tokenizer = Whitespace()
	output = tokenizer.encode("Hello, y'all! How are you 😁 ?")
	print(output.tokens)
	```

- View container running logs

	```bash
	docker logs -f my-tokenizers
	```

- To get an interactive shell

	```bash
	docker exec -it my-tokenizers /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
