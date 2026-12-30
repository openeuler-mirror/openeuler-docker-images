# Quick reference
- The official GLEAN docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# glean-gene | openEuler
GLEAN is an unsupervised learning system to integrate disparate sources of gene structure evidence (gene model predictions, EST/protein genomic sequence alignments, SAGE/peptide tags, etc) to produce a consensus gene prediction, without prior training.

GLEAN provides:
- glean-lca to collate data from a MySQL Bio::DB::GFF database and calculate performance estimates for each evidence source.
- glean-dp to generate gene models from the collated data.
- glean-overlap and auxiliary Perl utilities for genomic evidence processing.

Learn more at [GLEAN download | SourceForge.net](https://sourceforge.net/projects/glean-gene/).

# Supported tags and respective Dockerfile links
The tag of each GLEAN docker image is consist of the version of GLEAN and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[1.0.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/glean-gene/1.0.1/24.03-lts-sp4/Dockerfile) | GLEAN 1.0.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.

- Obtain the GLEAN docker image from DockerHub:

	```bash
	docker pull openeuler/glean-gene:{Tag}
	```

- Run the Docker container to launch the GLEAN environment:

	```bash
	docker run -it openeuler/glean-gene:{Tag}
	```

- Verify the installation inside the container:

	```bash
	which glean-lca glean-dp glean-overlap
	```

- Collate evidence from a MySQL Bio::DB::GFF database:

	```bash
	glean-lca --param myparams.yaml --database fly --user me --password youbetchya > fly.dat
	```

- Generate gene models from the collated data:

	```bash
	cat fly.dat | glean-dp --gff --minlen 45 > fly.gff
	```

- View the logs of a running container:

	```bash
	docker logs <container>
	```

- Open an interactive shell inside a running container:

	```bash
	docker exec -it <container> bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
