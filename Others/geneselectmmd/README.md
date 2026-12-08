# Quick reference

- The official GeneSelectMMD docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# GeneSelectMMD | openEuler
Gene selection based on a mixture of marginal distributions.

Learn more on [Bioconductor - GeneSelectMMD](https://bioconductor.org/packages/GeneSelectMMD/).

# Supported tags and respective Dockerfile links
The tag of each GeneSelectMMD docker image is consist of the version of GeneSelectMMD and the version of basic image. The details are as follows:

| Tags | Currently |  Architectures|
|--|--|--|
|[2.58.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/geneselectmmd/2.58.0/24.03-lts-sp4/Dockerfile) | GeneSelectMMD 2.58.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the GeneSelectMMD docker image from DockerHub:
	```docker pull openeuler/geneselectmmd:{Tag}```
- Run the Docker container to launch the GeneSelectMMD R environment.
	```docker run -it openeuler/geneselectmmd:{Tag}```
- View the logs of a running container:
	```docker logs <container>```
- Open an interactive shell inside a running container:
	```docker exec -it <container> bash```
- Verify the installation inside the container:
	```R -e "library(GeneSelectMMD); packageVersion('GeneSelectMMD')"```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
