# Quick reference

- The official fastseg docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# fastseg | openEuler
fastseg implements a very fast and efficient segmentation algorithm. It has similar functionality as DNACopy (Olshen and Venkatraman 2004), but is considerably faster and more flexible. fastseg can segment data from DNA microarrays and data from next generation sequencing for example to detect copy number segments. Further it can segment data from RNA microarrays like tiling arrays to identify transcripts. Most generally, it can segment data given as a matrix or as a vector. Various data formats can be used as input to fastseg like expression set objects for microarrays or GRanges for sequencing data. The segmentation criterion of fastseg is based on a statistical test in a Bayesian framework, namely the cyber t-test (Baldi 2001). The speed-up arises from the facts, that sampling is not necessary in for fastseg and that a dynamic programming approach is used for calculation of the segments' first and higher order moments.

Learn more on [Bioconductor - fastseg](https://bioconductor.org/packages/fastseg/).

# Supported tags and respective Dockerfile links
The tag of each fastseg docker image is consist of the version of fastseg and the version of basic image. The details are as follows:

| Tags | Currently |  Architectures|
|--|--|--|
|[1.60.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/fastseg/1.60.0/24.03-lts-sp4/Dockerfile) | fastseg 1.60.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the fastseg docker image from DockerHub:
	```docker pull openeuler/fastseg:{Tag}```
- Run the Docker container to launch the fastseg R environment.
	```docker run -it openeuler/fastseg:{Tag}```
- View the logs of a running container:
	```docker logs <container>```
- Open an interactive shell inside a running container:
	```docker exec -it <container> bash```
- Verify the installation inside the container:
	```R -e "library(fastseg); packageVersion('fastseg')"```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
