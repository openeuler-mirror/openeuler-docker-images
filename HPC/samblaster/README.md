# Quick reference

- The official samblaster docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# samblaster | openEuler
Current samblaster docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

samblaster is a fast and flexible program for marking duplicates in read-id grouped paired-end SAM files. It can also optionally output discordant read pairs and/or split read mappings to separate SAM files, and/or unmapped/clipped reads to a separate FASTQ file.

Learn more on [GitHub - GregoryFaust/samblaster: samblaster: a tool to mark duplicates and extract discordant and split reads from sam files.](https://github.com/GregoryFaust/samblaster).

# Supported tags and respective Dockerfile links
The tag of each `samblaster` docker image is consist of the version of `samblaster` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[0.1.26-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/samblaster/0.1.26/24.03-lts-sp4/Dockerfile)| samblaster 0.1.26 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/samblaster` image from docker

	```bash
	docker pull openeuler/samblaster:{Tag}
	```

- Start a container to check the samblaster version

	```bash
	docker run --rm openeuler/samblaster:{Tag} samblaster --version
	```

- Run samblaster on a mounted working directory

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/samblaster:{Tag} samblaster -i input.sam -o output.sam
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
