# Quick reference

- The official flye docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# flye | openEuler
Flye is a de novo assembler for single-molecule sequencing reads, such as those produced by PacBio and Oxford Nanopore Technologies. It is designed for a wide range of datasets, from small bacterial projects to large mammalian-scale assemblies. The package represents a complete pipeline: it takes raw PacBio / ONT reads as input and outputs polished contigs. Flye also has a special mode for metagenome assembly.

Learn more on [GitHub - mikolmogorov/Flye: De novo assembler for single molecule sequencing reads using repeat graphs](https://github.com/mikolmogorov/Flye).

# Supported tags and respective Dockerfile links
The tag of each flye docker image is consist of the version of flye and the version of basic image. The details are as follows
| Tags | Currently |  Architectures|
|--|--|--|
|[2.9.7-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/flye/2.9.7/24.03-lts-sp4/Dockerfile) | Flye 2.9.7 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the flye docker image from DockerHub:
	```
	docker pull openeuler/flye:{Tag}
	```
- Start a flye container:
	```
	docker run -dit --name my-flye openeuler/flye:{Tag} sleep infinity
	```
- Run Flye assembly on input reads mounted into the container:
	```
	docker run --rm -v $(pwd):/workspace openeuler/flye:{Tag} flye --nano-raw /workspace/reads.fastq --out-dir /workspace/flye_out
	```
- View the logs of a running container:
	```
	docker logs -f my-flye
	```
- Open an interactive shell inside a running container:
	```
	docker exec -it my-flye /bin/bash
	```
- Verify the installation inside the container:
	```
	flye --version
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
