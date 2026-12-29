# Quick reference

- The official GraphMap2 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# GraphMap2 | openEuler
GraphMap is a novel mapper targeted at aligning long, error-prone third-generation sequencing data. It is designed to handle Oxford Nanopore MinION 1d and 2d reads with very high sensitivity and accuracy, and also presents a significant improvement over the state-of-the-art for PacBio read mappers. GraphMap2 provides:
- Mapping position agnostic to alignment parameters.
- Consistently very high sensitivity and precision across different error profiles, rates and sequencing technologies even with default parameters.
- Circular genome handling to resolve coverage drops near ends of the genome.
- E-value.
- Meaningful mapping quality.
- Various alignment strategies (semiglobal bit-vector and Gotoh, anchored).
- Overlapping of reads for de novo assembly.
- Transcriptome mapping through internal construction of a transcriptome from a given genomic reference and a GTF file.

Learn more on [GraphMap2 - A highly sensitive and accurate mapper for long, error-prone reads](https://github.com/lbcb-sci/graphmap2).

# Supported tags and respective Dockerfile links
The tag of each `graphmap` docker image is consist of the version of `graphmap` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[0.6.4-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/graphmap/0.6.4/24.03-lts-sp4/Dockerfile)| GraphMap2 0.6.4 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/graphmap` image from docker

	```bash
	docker pull openeuler/graphmap:{Tag}
	```

- Start a container to launch the GraphMap2 environment

	```bash
	docker run -it --name graphmap-container openeuler/graphmap:{Tag}
	```

- View the logs of the running container

	```bash
	docker logs graphmap-container
	```

- Open an interactive shell inside the running container

	```bash
	docker exec -it graphmap-container /bin/bash
	```

- Verify the installation inside the container

	```bash
	graphmap2
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
