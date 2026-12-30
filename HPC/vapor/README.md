# Quick reference

- The official vapor docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# vapor | openEuler
Current vapor docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

VAPOR is a tool for classification of Influenza samples from raw short read sequence data for downstream bioinformatics analysis. VAPOR is provided with a fasta file of full-length sequences (> 20,000) for a given segment, a set of reads, and attempts to retrieve a reference that is closest to the sample strain.

Learn more on [GitHub - connor-lab/vapor · GitHub](https://github.com/connor-lab/vapor/).

# Supported tags and respective Dockerfile links
The tag of each vapor container image is consist of the version of vapor and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[1.0.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/vapor/1.0.3/24.03-lts-sp4/Dockerfile)| VAPOR 1.0.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Pull the `openeuler/vapor` image from `hub.docker.com`
	```
	docker pull openeuler/vapor:{Tag}
	```
- Start a `vapor` container
	```
	docker run -it --name my-vapor openeuler/vapor:{Tag}
	```
	Now, you can run VAPOR according to the [VAPOR documentation](https://github.com/connor-lab/vapor/):
	```
	vapor.py -fa HA_sequences.fa -fq reads_1.fq.gz reads_2.fq.gz
	```
- View the container logs
	```
	docker logs my-vapor
	```
- Open a shell inside the running container
	```
	docker exec -it my-vapor bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
