# Quick reference

- The official deepTools docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# deepTools | openEuler
deepTools addresses the challenge of handling the large amounts of data that are now routinely generated from DNA sequencing centers. deepTools contains useful modules to process the mapped reads data for multiple quality checks, creating **normalized coverage files** in standard bedGraph and bigWig file formats, that allow comparison between different files (for example, treatment and control). Finally, using such normalized and standardized files, deepTools can create many publication-ready  **visualizations** to identify enrichments and for functional annotations of the genome.

Learn more on [deepTools: tools for exploring deep sequencing data — deepTools 4.1.0 documentation](https://deeptools.readthedocs.io/en/latest/).

# Supported tags and respective Dockerfile links
The tag of each deeptools docker image is consist of the version of deeptools and the version of basic image. The details are as follows
| Tags | Currently | Architectures |
|--|--|--|
|[4.1.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/deeptools/4.1.0/24.03-lts-sp4/Dockerfile) | deepTools 4.1.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the deeptools docker image from DockerHub:
	```bash
	docker pull openeuler/deeptools:{Tag}
	```
- Show the installed deepTools version:
	```bash
	docker run --rm openeuler/deeptools:{Tag} deeptools --version
	```
- Start an interactive container to launch the deepTools environment:
	```bash
	docker run -it --rm openeuler/deeptools:{Tag} bash
	```
- Run a deepTools tool with the current directory mounted as /data:
	```bash
	docker run --rm -v $(pwd):/data -w /data openeuler/deeptools:{Tag} bamCoverage --help
	```
- Start a background container for log inspection and command execution:
	```bash
	docker run -dit --name my-deeptools --entrypoint /bin/bash openeuler/deeptools:{Tag} -c 'exec sleep infinity'
	```
- View the logs of the running container:
	```bash
	docker logs my-deeptools
	```
- Open an interactive shell inside the running container:
	```bash
	docker exec -it my-deeptools bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
