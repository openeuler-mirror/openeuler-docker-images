# Quick reference
- The official HISAT2 docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# HISAT2 | openEuler
HISAT2 is a fast and sensitive alignment program for mapping next-generation sequencing reads (whole-genome, transcriptome, and exome sequencing data) to a population of human genomes (as well as to a single reference genome). Based on an extension of BWT for a graph [1], we designed and implemented a graph FM index (GFM), an original approach and its first implementation to the best of our knowledge. In addition to using one global GFM index that represents general population, HISAT2 uses a large set of small GFM indexes that collectively cover the whole genome (each index representing a genomic region of 56 Kbp, with 55,000 indexes needed to cover human population). These small indexes (called local indexes) combined with several alignment strategies enable effective alignment of sequencing reads. This new indexing scheme is called Hierarchical Graph FM index (HGFM). We have developed HISAT2 based on the HISAT [2] and Bowtie 2 [3] implementations.

Learn more on [HISAT2](https://daehwankimlab.github.io/hisat2/).

# Supported tags and respective Dockerfile links
The tag of each HISAT2 docker image is consist of the version of HISAT2 and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.2.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/hisat2/2.2.3/24.03-lts-sp4/Dockerfile) | HISAT2 2.2.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/hisat2` image from docker

	```bash
	docker pull openeuler/hisat2:{Tag}
	```

- Start an interactive container to use the HISAT2 environment

	```bash
	docker run -it --name my-hisat2 openeuler/hisat2:{Tag}
	```

- Verify the installation inside the container

	```bash
	docker run --rm openeuler/hisat2:{Tag} hisat2 --version
	```

- Check the logs of the running container

	```bash
	docker logs -f my-hisat2
	```

- Open an interactive shell inside the running container

	```bash
	docker exec -it my-hisat2 bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
