# Quick reference

- The official Meraculous docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community)

# Meraculous | openEuler
Meraculous is a whole genome assembler for Next Generation Sequencing data, geared for large genomes. It's hybrid k-mer/read-based approach capitalizes on the high accuracy of Illumina sequence by eschewing an explicit error correction step which we argue to be redundant with the assembly process. Meraculous achieves high performance with large datasets by utilizing lightweight data structures and multi-threaded parallelization, allowing to assemble human-sized genomes on a high-cpu cluster in under a day. The process pipeline implements a highly transparent and portable model of job control and monitoring where different assembly stages can be executed and re-executed separately or in unison on a wide variety of architectures.
Learn more at [Meraculous](https://jgi.doe.gov/data-and-tools/meraculous).

# Supported tags and respective Dockerfile links
The tag of each Meraculous docker image is consist of the version of Meraculous and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.2.6-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/meraculous/2.2.6/24.03-lts-sp4/Dockerfile) | Meraculous 2.2.6 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the Meraculous docker image from DockerHub:
	```
	docker pull openeuler/meraculous:{Tag}
	```
- Start the Meraculous container:
	```
	docker run -dit --name my-meraculous openeuler/meraculous:{Tag} sleep infinity
	```
- View the container logs:
	```
	docker logs -f my-meraculous
	```
- Open an interactive shell inside the container:
	```
	docker exec -it my-meraculous /bin/bash
	```
- Verify the installation inside the container:
	```
	run_meraculous.sh -h
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
