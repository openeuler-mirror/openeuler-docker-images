# Quick reference

- The official pigz docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# pigz | openEuler

Current pigz docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

pigz, which stands for Parallel Implementation of GZip, is a fully functional replacement for gzip that exploits multiple processors and multiple cores to the hilt when compressing data.

Learn more on [pigz - Parallel gzip](https://zlib.net/pigz/).

# Supported tags and respective Dockerfile links

The tag of each `pigz` docker image is consist of the version of `pigz` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.8-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/pigz/2.8/24.03-lts-sp4/Dockerfile) | pigz 2.8 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/pigz` image from docker

	```bash
	docker pull openeuler/pigz:{Tag}
	```

- Show the version of pigz

	```bash
	docker run --rm openeuler/pigz:{Tag} pigz --version
	```

- Compress a file using multiple processors

	Place `data.txt` in the current directory and run:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/pigz:{Tag} pigz -k data.txt
	```

- Decompress a file to standard output

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/pigz:{Tag} pigz -dc data.txt.gz
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-pigz openeuler/pigz:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-pigz
	```

- To get an interactive shell

	```bash
	docker exec -it my-pigz bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
