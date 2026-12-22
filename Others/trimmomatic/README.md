# Quick reference

- The official Trimmomatic docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Trimmomatic | openEuler

Current Trimmomatic docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

A Java-based processing and trimming tool for Illumina NGS sequencing data, developed by the [Usadel lab](http://www.usadellab.org/), capable of single-end and paired-end read handling.

Learn more on [USADELLAB.org - Trimmomatic: A flexible read trimming tool for Illumina NGS data](http://www.usadellab.org/cms/?page=trimmomatic).

# Supported tags and respective Dockerfile links

The tag of each `trimmomatic` docker image is consist of the version of `trimmomatic` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [0.42-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/trimmomatic/0.42/24.03-lts-sp4/Dockerfile) | Trimmomatic 0.42 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/trimmomatic` image from docker

	```bash
	docker pull openeuler/trimmomatic:{Tag}
	```

- Print the Trimmomatic version

	```bash
	docker run --rm openeuler/trimmomatic:{Tag} -version
	```

- Run single-end trimming on data in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/trimmomatic:{Tag} SE input.fq.gz output.fq.gz ILLUMINACLIP:TruSeq3-SE.fa:2:30:10 LEADING:3 TRAILING:3 SLIDINGWINDOW:4:15 MINLEN:36
	```

- Start a Trimmomatic container

	```bash
	docker run -it --name my-trimmomatic --entrypoint /bin/bash openeuler/trimmomatic:{Tag}
	```

- View container running logs

	```bash
	docker logs -f my-trimmomatic
	```

- To get an interactive shell

	```bash
	docker exec -it my-trimmomatic /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
