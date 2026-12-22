# Quick reference

- The official MetaEuk docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# MetaEuk | openEuler

Current MetaEuk docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

MetaEuk is a modular toolkit designed for large-scale gene discovery and annotation in eukaryotic metagenomic contigs. MetaEuk combines the fast and sensitive homology search capabilities of MMseqs2 with a dynamic programming procedure to recover optimal exons sets. It reduces redundancies in multiple discoveries of the same gene and resolves conflicting gene predictions on the same strand. MetaEuk is GPLv3-licensed open source software that is implemented in C++ and available for Linux and macOS. The software is designed to run efficiently on multiple cores.

Learn more on [GitHub - soedinglab/metaeuk: MetaEuk - sensitive, high-throughput gene discovery and annotation for large-scale eukaryotic metagenomics](https://github.com/soedinglab/metaeuk).

# Supported tags and respective Dockerfile links

The tag of each `metaeuk` docker image is consist of the version of `metaeuk` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[7.bba0d80-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/metaeuk/7.bba0d80/24.03-lts-sp4/Dockerfile) | MetaEuk 7.bba0d80 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/metaeuk` image from docker

	```bash
	docker pull openeuler/metaeuk:{Tag}
	```

- Display the MetaEuk command line help

	```bash
	docker run --rm openeuler/metaeuk:{Tag} metaeuk --help
	```

- Run the easy-predict workflow on contigs and reference proteins

	Place `contigs.fna` and `proteins.faa` in the current directory and run:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/metaeuk:{Tag} \
	    metaeuk easy-predict contigs.fna proteins.faa predsResults /tmp/metaeuk-tmp
	```

	It will result in `predsResults.fas` (protein sequences), `predsResults.codon.fas`, `predsResults.headersMap.tsv` and `predsResults.gff`.

- Start a long-running container for exploration

	```bash
	docker run -d --name my-metaeuk openeuler/metaeuk:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-metaeuk
	```

- To get an interactive shell

	```bash
	docker exec -it my-metaeuk bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
