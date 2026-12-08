# Quick reference

- The official kebabs docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# kebabs | openEuler
The 'kebabs' package provides functionality for kernel based analysis of biological sequences via Support Vector Machine (SVM) based methods. Biological sequences include DNA, RNA, and amino acid (AA) sequences. Sequence kernels define similarity measures between sequences. The package implements some of the most important kernels for sequence analysis in a very flexible and efficient way and extends the standard position-independent functionality of these kernels in a novel way to take the position of patterns in the sequences into account for the similarity measure.

Learn more on [Bioconductor - kebabs](https://bioconductor.org/packages/kebabs/).

# Supported tags and respective Dockerfile links
The tag of each kebabs docker image is consist of the version of kebabs and the version of basic image. The details are as follows
| Tags | Currently |  Architectures|
|--|--|--|
|[1.48.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/kebabs/1.48.0/24.03-lts-sp4/Dockerfile) | kebabs 1.48.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the kebabs docker image from DockerHub:
	```docker pull openeuler/kebabs:{Tag}```
- Run the Docker container to launch the kebabs R environment.
	```docker run -it openeuler/kebabs:{Tag}```
- View the logs of a running container:
	```docker logs <container>```
- Open an interactive shell inside a running container:
	```docker exec -it <container> bash```
- Verify the installation inside the container:
	```R -e "library(kebabs); packageVersion('kebabs')"```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
