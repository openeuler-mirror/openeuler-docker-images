# Quick reference

- The official genefilter docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).
# genefilter | openEuler
genefilter: methods for filtering genes from high-throughput experiments. Some basic functions for filtering genes.

Learn more on [Bioconductor - genefilter](https://bioconductor.org/packages/genefilter/).

# Supported tags and respective Dockerfile links
The tag of each genefilter docker image is consist of the version of genefilter and the version of basic image. The details are as follows
| Tags | Currently |  Architectures|
|--|--|--|
|[1.96.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/genefilter/1.96.0/24.03-lts-sp4/Dockerfile) | genefilter 1.96.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the genefilter docker image from DockerHub:
	```docker pull openeuler/genefilter:{Tag}```
- Run the Docker container to launch the genefilter R environment.
	```docker run -it --name my-genefilter openeuler/genefilter:{Tag}```
- View the logs of a running container:
	```docker logs my-genefilter```
- Open an interactive shell inside a running container:
	```docker exec -it my-genefilter bash```
- Verify the installation inside the container:
	```R -e "library(genefilter); packageVersion('genefilter')"```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
