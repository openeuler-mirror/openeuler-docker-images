# Quick reference

- The official ABySS docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# ABySS | openEuler
ABySS is a *de novo* sequence assembler intended for short paired-end reads and genomes of all sizes.

Learn more on [ABySS | Genome Sciences Centre](https://www.bcgsc.ca/platform/bioinfo/software/abyss).

# Supported tags and respective Dockerfile links
The tag of each ABySS docker image is consist of the version of ABySS and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.3.10-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/abyss/2.3.10/24.03-lts-sp4/Dockerfile) | ABySS 2.3.10 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the ABySS docker image from DockerHub:
	```
	docker pull openeuler/abyss:{Tag}
	```
- Run the Docker container to launch the ABySS environment:
	```
	docker run -it openeuler/abyss:{Tag}
	```
- Verify the installation inside the container:
	```
	abyss-pe version
	```
- Start a long-running container for exploration:
	```
	docker run -dit --name my-abyss openeuler/abyss:{Tag} sleep infinity
	```
- View the logs of a running container:
	```
	docker logs my-abyss
	```
- Open an interactive shell inside a running container:
	```
	docker exec -it my-abyss bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
