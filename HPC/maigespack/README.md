# Quick reference

- The official maigesPack docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# maigesPack | openEuler
Functions to handle cDNA microarray data, including several methods of data analysis. This package uses functions of various other packages together with other functions in a coordinated way to handle and analyse cDNA microarray data.

Learn more on [Bioconductor - maigesPack](https://bioconductor.org/packages/3.17/bioc/html/maigesPack.html).

# Supported tags and respective Dockerfile links
The tag of each maigesPack docker image is consist of the version of maigesPack and the version of basic image. The details are as follows:

| Tags | Currently | Architectures|
|--|--|--|
|[1.64.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/maigespack/1.64.0/24.03-lts-sp4/Dockerfile) | maigesPack 1.64.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the maigesPack docker image from DockerHub:
	```docker pull openeuler/maigespack:{Tag}```
- Run the Docker container to launch the maigesPack R environment.
	```docker run -it openeuler/maigespack:{Tag}```
- View the logs of a running container:
	```docker logs <container>```
- Open an interactive shell inside a running container:
	```docker exec -it <container> bash```
- Verify the installation inside the container:
	```R -e "library(maigesPack); packageVersion('maigesPack')"```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
