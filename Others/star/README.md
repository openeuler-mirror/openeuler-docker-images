# Quick reference

- The official STAR docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# STAR | openEuler

Current STAR docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

STAR (Spliced Transcripts Alignment to a Reference) is an RNA-seq aligner.

This release was tested with the default parameters for human and mouse genomes. Mammal genomes require at least 16GB of RAM, ideally 32GB.

Learn more on [STAR](https://github.com/alexdobin/STAR).

# Supported tags and respective Dockerfile links

The tag of each `star` docker image is consist of the version of `STAR` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.7.11-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/star/2.7.11/24.03-lts-sp4/Dockerfile) | STAR 2.7.11 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/star` image from docker

	```bash
	docker pull openeuler/star:{Tag}
	```

- Display the STAR version

	```bash
	docker run --rm openeuler/star:{Tag} STAR --version
	```

- Generate a genome index

	Place the reference genome `genome.fa` and the annotation `genes.gtf` in the current directory, then run:

	```bash
	docker run --rm -v "$PWD":/data -w /data openeuler/star:{Tag} \
	    STAR --runMode genomeGenerate --runThreadN 8 \
	    --genomeDir ./GenomeDir --genomeFastaFiles genome.fa --sjdbGTFfile genes.gtf
	```

- Align paired-end reads

	```bash
	docker run --rm -v "$PWD":/data -w /data openeuler/star:{Tag} \
	    STAR --runThreadN 8 --genomeDir ./GenomeDir \
	    --readFilesIn reads_1.fastq reads_2.fastq --outFileNamePrefix output/
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-star openeuler/star:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-star
	```

- To get an interactive shell

	```bash
	docker exec -it my-star bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
