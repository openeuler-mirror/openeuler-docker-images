# Quick reference

- The official MUSCLE docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# MUSCLE | openEuler

Muscle is widely-used software for making multiple alignments of biological sequences.

Muscle achieves highest scores on Balibase, Bralibase and Balifam benchmark tests and scales to thousands of sequences or structures on a commodity desktop computer.

Muscle supports generating an ensemble of alternative alignments with the same high accuracy obtained with default parameters.

Learn more on [MUSCLE](https://drive5.com/muscle5/).

# Supported tags and respective Dockerfile links

The tag of each `muscle` docker image is consist of the version of `muscle` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
| [5.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/muscle/5.3/24.03-lts-sp4/Dockerfile) | Muscle 5.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.

- Pull the `openeuler/muscle` image from docker

	```bash
	docker pull openeuler/muscle:{Tag}
	```

- Start a container with your data directory mounted

	```bash
	docker run -dit --name my-muscle -v /path/to/data:/data openeuler/muscle:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-muscle
	```

- Align FASTA input and write aligned FASTA (AFA) output

	```bash
	docker exec -it my-muscle muscle -align /data/input.fa -output /data/aln.afa
	```

- To get an interactive shell

	```bash
	docker exec -it my-muscle /bin/bash
	```

- Verify the installed MUSCLE version

	```bash
	docker exec -it my-muscle muscle -version
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
