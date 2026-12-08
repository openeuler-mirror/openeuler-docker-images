# Quick reference

- The official biovizBase docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# biovizBase | openEuler
The biovizBase package is designed to provide a set of utilities, color schemes and conventions for genomic data. It serves as the base for various high-level packages for biological data visualization. This saves development effort and encourages consistency.

Learn more on [Bioconductor - biovizBase](https://bioconductor.org/packages/biovizBase/).

# Supported tags and respective Dockerfile links
The tag of each biovizBase docker image is consist of the version of biovizBase and the version of basic image. The details are as follows:

| Tags | Currently |  Architectures|
|--|--|--|
|[1.62.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/biovizbase/1.62.0/24.03-lts-sp4/Dockerfile) | biovizBase 1.62.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the biovizBase docker image from DockerHub:
	```docker pull openeuler/biovizbase:{Tag}```
- Run the Docker container to launch the biovizBase R environment.
	```docker run -it openeuler/biovizbase:{Tag}```
- View the logs of a running container:
	```docker logs <container>```
- Open an interactive shell inside a running container:
	```docker exec -it <container> bash```
- Verify the installation inside the container:
	```R -e "library(biovizBase); packageVersion('biovizBase')"```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
