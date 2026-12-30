# Quick reference

- The official Primer3 docker image.

- Maintained by: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative), [openEuler](https://atomgit.com/openeuler/community).

# Primer3 | openEuler
Design PCR primers from DNA sequence. Widely used (190k Google hits for "primer3"). From mispriming libraries to sequence quality data to the generation of internal oligos, primer3 does it. C&perl.

Learn more on [Primer3](https://primer3.org/).

# Supported tags and respective Dockerfile links
The tag of each primer3 docker image is consist of the version of primer3 and the version of basic image. The details are as follows:

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.6.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/primer3/2.6.1/24.03-lts-sp4/Dockerfile) | primer3 2.6.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the primer3 docker image from DockerHub:
	```bash
	docker pull openeuler/primer3:{Tag}
	```
- Run the Docker container to launch the primer3 environment:
	```bash
	docker run -it --name my-primer3 openeuler/primer3:{Tag}
	```
- Run primer3_core on an input file inside the container:
	```bash
	primer3_core /path/to/input.txt
	```
- View the logs of a running container:
	```bash
	docker logs -f my-primer3
	```
- Open an interactive shell inside a running container:
	```bash
	docker exec -it my-primer3 bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
