# Quick reference

- The official 3d-dna docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# 3d-dna | openEuler

Current 3d-dna docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

This version of the pipeline (201008) adds a JBAT-compatible phasing module to the pipeline.

For a detailed description of the pipeline and how it integrates with other tools designed by the Aiden Lab see [Genome Assembly Cookbook](http://aidenlab.org/assembly/manual_180322.pdf) on https://www.dnazoo.org/methods.

This software is distributed under The MIT License (MIT).

Learn more on [Aiden Lab - The Center for Genome Architecture - University of Texas Medical Branch](https://aidenlab.org/).

# Supported tags and respective Dockerfile links

The tag of each `3d-dna` docker image is consist of the version of `3d-dna` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[201008-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/3d-dna/201008/24.03-lts-sp4/Dockerfile) | 3d-dna 201008 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/3d-dna` image from docker

	```bash
	docker pull openeuler/3d-dna:{Tag}
	```

- Display the 3D-DNA pipeline command line help

	```bash
	docker run --rm openeuler/3d-dna:{Tag} run-asm-pipeline.sh --help
	```

- Run the 3D-DNA assembly pipeline

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/3d-dna:{Tag} \
	    run-asm-pipeline.sh assembly.fasta merged_nodups.txt
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-3d-dna openeuler/3d-dna:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-3d-dna
	```

- To get an interactive shell

	```bash
	docker exec -it my-3d-dna bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
