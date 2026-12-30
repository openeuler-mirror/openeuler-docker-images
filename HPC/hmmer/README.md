# Quick reference

- The official HMMER docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# HMMER | openEuler
HMMER searches biological sequence databases for homologous sequences, using either single sequences or multiple sequence alignments as queries. HMMER implements a technology called "profile hidden Markov models" (profile HMMs). HMMER is used by many protein family domain databases and large-scale annotation pipelines, including many members of the InterPro Consortium.

Learn more on [HMMER](https://www.hmmer.org/).

# Supported tags and respective Dockerfile links
The tag of each `hmmer` docker image is consist of the version of `hmmer` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[3.4-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/hmmer/3.4/24.03-lts-sp4/Dockerfile)| HMMER 3.4 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/hmmer` image from DockerHub

	```bash
	docker pull openeuler/hmmer:{Tag}
	```

- Run the `hmmsearch` command to check the HMMER version and usage

	```bash
	docker run --rm openeuler/hmmer:{Tag} hmmsearch -h
	```

- Run a search against a mounted sequence database

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/hmmer:{Tag} hmmsearch query.hmm targets.fa
	```

- View the logs of a running container

	```bash
	docker logs <container>
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it <container> bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
