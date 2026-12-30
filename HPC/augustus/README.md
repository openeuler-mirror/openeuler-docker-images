# Quick reference
- The official AUGUSTUS docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# AUGUSTUS | openEuler
AUGUSTUS is a program to find genes and their structures in one or more genomes. It can be used as an ab initio program, which means it bases its prediction purely on the sequence. AUGUSTUS may also incorporate hints on the gene structure coming from extrinsic sources such as RNA-Seq, EST, MS/MS, protein alignments and syntenic genomic alignments.

Learn more on [Augustus: gene prediction](https://bioinf.uni-greifswald.de/augustus/).

# Supported tags and respective Dockerfile links
The tag of each AUGUSTUS docker image is consist of the version of AUGUSTUS and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[3.6.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/augustus/3.6.0/24.03-lts-sp4/Dockerfile) | AUGUSTUS 3.6.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the AUGUSTUS docker image from DockerHub:
	```bash
	docker pull openeuler/augustus:{Tag}
	```
- Run the Docker container to launch the AUGUSTUS environment:
	```bash
	docker run -it --name my-augustus openeuler/augustus:{Tag}
	```
- View the logs of a running container:
	```bash
	docker logs my-augustus
	```
- Open an interactive shell inside a running container:
	```bash
	docker exec -it my-augustus bash
	```
- Verify the installation inside the container:
	```bash
	augustus
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
