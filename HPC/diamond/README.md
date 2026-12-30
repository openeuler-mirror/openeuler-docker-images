# Quick reference

- The official DIAMOND docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# DIAMOND | openEuler
DIAMOND is a sequence aligner for protein and translated DNA searches, designed for high performance analysis of big sequence data. The key features are:
- Pairwise alignment of proteins and translated DNA at 100x-10,000x speed of BLAST.
- Clustering protein sequences with high sensitivity and scalability including linear-time scaling and parallelization across many compute nodes.
- Frameshift alignments for long read analysis.
- Low resource requirements and suitable for running on standard desktops or laptops.
- Various output formats, including BLAST pairwise, tabular and XML, as well as taxonomic classification.

Learn more on [DIAMOND](https://github.com/bbuchfink/diamond).

# Supported tags and respective Dockerfile links
The tag of each DIAMOND docker image is consist of the version of DIAMOND and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.2.9-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/diamond/2.2.9/24.03-lts-sp4/Dockerfile) | DIAMOND 2.2.9 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/diamond` image from docker

	```bash
	docker pull openeuler/diamond:{Tag}
	```

- Start a container to check the DIAMOND version

	```bash
	docker run --rm openeuler/diamond:{Tag} diamond version
	```

- Build a DIAMOND database from protein sequences

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/diamond:{Tag} diamond makedb --in proteins.fasta -d mydb
	```

- Search protein sequences against a DIAMOND database

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/diamond:{Tag} diamond blastp -d mydb -q queries.fasta -o matches.tsv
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
