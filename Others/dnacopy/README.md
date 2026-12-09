# Quick reference

- The official DNAcopy docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# DNAcopy | openEuler
Bioconductor package implementing the circular binary segmentation (CBS) algorithm to segment DNA copy number data and identify genomic regions with abnormal copy number.

Learn more on [Bioconductor - DNAcopy](https://bioconductor.org/packages/DNAcopy/).

# Supported tags and respective Dockerfile links
The tag of each DNAcopy docker image is consist of the version of DNAcopy and the version of basic image. The details are as follows:

| Tags | Currently |  Architectures|
|--|--|--|
|[1.88.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/dnacopy/1.88.0/24.03-lts-sp4/Dockerfile) | DNAcopy 1.88.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the DNAcopy docker image from DockerHub:
	```docker pull openeuler/dnacopy:{Tag}```
- Run the Docker container to launch the DNAcopy R environment.
	```docker run -it openeuler/dnacopy:{Tag}```
- View the logs of a running container:
	```docker logs <container>```
- Open an interactive shell inside a running container:
	```docker exec -it <container> bash```
- Verify the installation inside the container:
	```R -e "library(DNAcopy); packageVersion('DNAcopy')"```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
