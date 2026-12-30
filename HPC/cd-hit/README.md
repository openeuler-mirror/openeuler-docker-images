# Quick reference

- The official cd-hit docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# cd-hit | openEuler
CD-HIT is a widely used program for clustering biological sequences to reduce sequence redundancy and improve the performance of other sequence analyses. CD-HIT was originally developed to cluster protein sequences to create reference databases with reduced redundancy and was then extended to support clustering nucleotide sequences and comparing two datasets. Since 4.8.1, cd-hit supports .gz format input file. The package includes:
- `cd-hit`: Cluster peptide sequences.
- `cd-hit-est`: Cluster nucleotide sequences.
- `cd-hit-2d`: Compare 2 peptide databases.
- `cd-hit-est-2d`: Compare 2 nucleotide databases.
- `cd-hit-454`: Identify duplicates from 454 reads.
- `cd-hit-div`: Split databases.
- `cd-hit-dup`, `cd-hit-lap`, `read-linker`: Auxiliary tools for identifying duplicates, overlapping reads and linking reads.
- Utility Perl scripts to help run and analyze CD-HIT jobs.

Learn more on [CD-HIT](http://cd-hit.org).

# Supported tags and respective Dockerfile links
The tag of each cd-hit docker image is consist of the version of cd-hit and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[4.8.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/cd-hit/4.8.1/24.03-lts-sp4/Dockerfile) | cd-hit 4.8.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/cd-hit` image from DockerHub:

	```bash
	docker pull openeuler/cd-hit:{Tag}
	```

- Start a container:

	```bash
	docker run -dit --name my-cd-hit openeuler/cd-hit:{Tag} sleep infinity
	```

- Run CD-HIT clustering with a mounted working directory:

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/cd-hit:{Tag} cd-hit -i input.fa -o output.fa -c 0.9
	```

- Verify the installation inside the container:

	```bash
	docker exec my-cd-hit cd-hit -h
	```

- View the logs of a running container:

	```bash
	docker logs my-cd-hit
	```

- Open an interactive shell inside a running container:

	```bash
	docker exec -it my-cd-hit bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
