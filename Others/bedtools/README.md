# Quick reference

- The official bedtools docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# bedtools | openEuler

Current bedtools docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Collectively, the bedtools utilities are a swiss-army knife of tools for a wide-range of genomics analysis tasks. The most widely-used tools enable genome arithmetic: that is, set theory on the genome. For example, bedtools allows one to intersect, merge, count, complement, and shuffle genomic intervals from multiple files in widely-used genomic file formats such as BAM, BED, GFF/GTF, VCF.

Learn more on [bedtools: a powerful toolset for genome arithmetic — bedtools 2.31.0 documentation](https://bedtools.readthedocs.io/en/latest/).

# Supported tags and respective Dockerfile links

The tag of each `bedtools` docker image is consist of the version of `bedtools` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.31.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/bedtools/2.31.1/24.03-lts-sp4/Dockerfile) | bedtools 2.31.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/bedtools` image from docker

	```bash
	docker pull openeuler/bedtools:{Tag}
	```

- Display the bedtools version

	```bash
	docker run --rm openeuler/bedtools:{Tag} bedtools --version
	```

- Intersect two BED files in the current directory

	Place `A.bed` and `B.bed` in the current directory and run:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/bedtools:{Tag} \
	    bedtools intersect -a A.bed -b B.bed
	```

- Merge overlapping intervals in a sorted BED file

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/bedtools:{Tag} \
	    bedtools merge -i sorted.bed
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-bedtools openeuler/bedtools:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-bedtools
	```

- To get an interactive shell

	```bash
	docker exec -it my-bedtools bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
