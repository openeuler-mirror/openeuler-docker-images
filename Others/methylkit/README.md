# Quick reference

- The official methylKit docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# methylKit | openEuler
methylKit is an R package for DNA methylation analysis and annotation from high-throughput bisulfite sequencing. The package is designed to deal with sequencing data from RRBS and its variants, but also target-capture methods and whole genome bisulfite sequencing. It also has functions to analyze base-pair resolution 5hmC data from experimental protocols such as oxBS-Seq and TAB-Seq. Methylation calling can be performed directly from Bismark aligned BAM files.

Learn more on [Bioconductor - methylKit](https://bioconductor.org/packages/release/bioc/html/methylKit.html).

# Supported tags and respective Dockerfile links
The tag of each methylKit docker image is consist of the version of methylKit and the version of basic image. The details are as follows:

| Tags | Currently |  Architectures|
|--|--|--|
|[1.40.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/methylkit/1.40.0/24.03-lts-sp4/Dockerfile) | methylKit 1.40.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the methylKit docker image from DockerHub:
	```docker pull openeuler/methylkit:{Tag}```
- Run the Docker container to launch the methylKit R environment.
	```docker run -it openeuler/methylkit:{Tag}```
- View the logs of a running container:
	```docker logs <container>```
- Open an interactive shell inside a running container:
	```docker exec -it <container> bash```
- Verify the installation inside the container:
	```R -e "library(methylKit); packageVersion('methylKit')"```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
