# Quick reference
- The official Prodigal docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Prodigal | openEuler
Prodigal is a fast, reliable protein-coding gene prediction tool for prokaryotic genomes. Prodigal provides:
- Prediction of protein-coding genes in GFF3, Genbank, or Sequin table format.
- Support for finished genomes, draft genomes, and metagenomes.
- Fast analysis, processing the E. coli K-12 genome in about 10 seconds on a modern laptop.
- Unsupervised machine learning that automatically learns genome properties such as RBS motif usage, start codon usage, and coding statistics.
- Handling of gaps and partial genes, with configurable behavior across runs of N's and at contig edges.
- Identification of translation initiation sites with confidence scores, RBS motifs, and related output.
Learn more at [Prodigal](https://github.com/hyattpd/Prodigal).

# Supported tags and respective Dockerfile links
The tag of each Prodigal docker image is consist of the version of Prodigal and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.6.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/prodigal/2.6.3/24.03-lts-sp4/Dockerfile) | Prodigal 2.6.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/prodigal` image from docker

	```bash
	docker pull openeuler/prodigal:{Tag}
	```

- Start a container to check the Prodigal version

	```bash
	docker run --rm openeuler/prodigal:{Tag} prodigal -v
	```

- Run Prodigal on a genome sequence with a mounted working directory

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/prodigal:{Tag} prodigal -i my.genome.fna -o my.genes -a my.proteins.faa
	```

- Run Prodigal in metagenomic mode

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/prodigal:{Tag} prodigal -i my.metagenome.fna -o my.genes -a my.proteins.faa -p meta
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
