# Quick reference

- The official MEGAHIT docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# MEGAHIT | openEuler

Current MEGAHIT docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

MEGAHIT is an ultra-fast and memory-efficient NGS assembler. It is optimized for metagenomes, but also works well on generic single genome assembly (small or mammalian size) and single-cell assembly.

Learn more on [MEGAHIT](https://github.com/voutcn/megahit).

# Supported tags and respective Dockerfile links

The tag of each `megahit` docker image consists of the version of `MEGAHIT` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.2.10-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/megahit/1.2.10/24.03-lts-sp4/Dockerfile) | MEGAHIT 1.2.10 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/megahit` image from docker

	```bash
	docker pull openeuler/megahit:{Tag}
	```

- Display the MEGAHIT version

	```bash
	docker run --rm openeuler/megahit:{Tag} megahit --version
	```

- Run MEGAHIT on the built-in toy dataset

	```bash
	docker run --rm openeuler/megahit:{Tag} megahit --test
	```

- Assemble paired-end reads in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/megahit:{Tag} \
	    megahit -1 reads_1.fq.gz -2 reads_2.fq.gz -o megahit_out
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-megahit openeuler/megahit:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-megahit
	```

- To get an interactive shell

	```bash
	docker exec -it my-megahit bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
