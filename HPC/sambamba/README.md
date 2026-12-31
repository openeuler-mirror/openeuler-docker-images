# Quick reference

- The official sambamba docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# sambamba | openEuler
Current sambamba docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Sambamba is a high performance, highly parallel, robust and fast tool (and library), written in the D programming language, for working with SAM and BAM files.

Learn more on [GitHub - biod/sambamba: Tools for working with SAM/BAM data](https://github.com/biod/sambamba).

# Supported tags and respective Dockerfile links
The tag of each `sambamba` docker image is consist of the version of `sambamba` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.0.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/sambamba/1.0.1/24.03-lts-sp4/Dockerfile)| Sambamba 1.0.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/sambamba` image from docker

	```bash
	docker pull openeuler/sambamba:{Tag}
	```

- Start a container to check the sambamba version

	```bash
	docker run --rm openeuler/sambamba:{Tag} sambamba --version
	```

- Convert a SAM file to BAM in a mounted working directory

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/sambamba:{Tag} sambamba view -S -f bam -o output.bam input.sam
	```

- Start a container in the background

	```bash
	docker run -dit --name my-sambamba openeuler/sambamba:{Tag} sleep infinity
	```

- View the logs of a running container

	```bash
	docker logs my-sambamba
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it my-sambamba bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
