# Quick reference

- The official fastp docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# fastp | openEuler
Current fastp docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

A tool designed to provide ultrafast all-in-one preprocessing and quality control for FastQ data. This tool is designed for processing short reads (i.e. Illumina NovaSeq, MGI), if you are looking for tools to process long reads (i.e. Nanopore, PacBio, Cyclone), please use [fastplong](https://github.com/OpenGene/fastplong).

fastp supports batch processing of multiple FASTQ files in a folder.

Learn more at [fastp](https://github.com/OpenGene/fastp).

# Supported tags and respective Dockerfile links
The tag of each fastp docker image is consist of the version of fastp and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.4.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/fastp/1.4.0/24.03-lts-sp4/Dockerfile) | fastp 1.4.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/fastp` image from docker

	```bash
	docker pull openeuler/fastp:{Tag}
	```

- Verify the installed fastp version

	```bash
	docker run --rm openeuler/fastp:{Tag} fastp --version
	```

- Process single end FastQ data from a mounted directory

	```bash
	docker run --rm -v "$PWD":/data -w /data openeuler/fastp:{Tag} fastp -i in.fq -o out.fq
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-fastp openeuler/fastp:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-fastp
	```

- To get an interactive shell

	```bash
	docker exec -it my-fastp bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
