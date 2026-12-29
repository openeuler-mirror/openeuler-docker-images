# Quick reference

- The official IDBA docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# IDBA | openEuler

Current IDBA docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

IDBA is the basic iterative de Bruijn graph assembler for second-generation sequencing reads. IDBA-UD, an extension of IDBA, is designed to utilize paired-end reads to assemble low-depth regions and use progressive depth on contigs to reduce errors in high-depth regions. It is a generic purpose assembler and epspacially good for single-cell and metagenomic sequencing data. IDBA-Hybrid is another update version of IDBA-UD, which can make use of a similar reference genome to improve assembly result. IDBA-Tran is an iterative de Bruijn graph assembler for RNA-Seq data.

Learn more on [GitHub - loneknightpy/idba · GitHub](https://github.com/loneknightpy/idba).

# Supported tags and respective Dockerfile links

The tag of each `idba` docker image is consist of the version of `idba` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.1.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/idba/1.1.3/24.03-lts-sp4/Dockerfile) | IDBA 1.1.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/idba` image from docker

	```bash
	docker pull openeuler/idba:{Tag}
	```

- Display the IDBA manual

	```bash
	docker run --rm openeuler/idba:{Tag} idba
	```

- Convert a FastQ file to a FastA file

	Place `read.fq` in the current directory and run:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/idba:{Tag} \
	    fq2fa read.fq read.fa
	```

- Run IDBA-UD on a FastA read file

	Place `read.fa` in the current directory and run:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/idba:{Tag} \
	    idba_ud -r read.fa -o output
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-idba openeuler/idba:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-idba
	```

- To get an interactive shell

	```bash
	docker exec -it my-idba bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
