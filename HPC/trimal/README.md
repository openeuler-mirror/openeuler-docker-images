# Quick reference

- The official trimAl docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# trimAl | openEuler

trimAl is a tool for the automated removal of spurious sequences or poorly aligned regions from a multiple sequence alignment.

trimAl can consider several parameters, alone or in multiple combinations, in order to select the most-reliable positions in the alignment.

Learn more on [trimAl — trimAl](https://trimal.readthedocs.io/en/latest/).

# Supported tags and respective Dockerfile links

The tag of each `trimal` docker image is consist of the version of `trimal` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
| [1.5.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/trimal/1.5.1/24.03-lts-sp4/Dockerfile) | trimAl 1.5.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.

- Pull the `openeuler/trimal` image from docker

	```bash
	docker pull openeuler/trimal:{Tag}
	```

- Start a container with your data directory mounted

	```bash
	docker run -dit --name my-trimal -v /path/to/data:/data openeuler/trimal:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-trimal
	```

- Trim a multiple sequence alignment with the automated1 method

	```bash
	docker exec -it my-trimal trimal -in /data/input.fa -out /data/output.fa -automated1
	```

- To get an interactive shell

	```bash
	docker exec -it my-trimal /bin/bash
	```

- Verify the installed trimAl version

	```bash
	docker exec -it my-trimal trimal --version
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
