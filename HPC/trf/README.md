# Quick reference
- The official TRF docker image.
- Maintained by: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative), [openEuler](https://atomgit.com/openeuler/community).

# TRF | openEuler
Tandem Repeats Finder (TRF) is a program to analyze DNA sequences and identify tandem repeats.
Learn more at [Tandem Repeats Finder](https://tandem.bu.edu/trf/trf.html).

# Supported tags and respective Dockerfile links
The tag of each TRF docker image is consist of the version of TRF and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[4.09.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/trf/4.09.1/24.03-lts-sp4/Dockerfile) | TRF 4.09.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the TRF docker image from DockerHub:
	```
	docker pull openeuler/trf:{Tag}
	```
- Start a long-running TRF container:
	```
	docker run -dit --name my-trf openeuler/trf:{Tag} sleep infinity
	```
- View the logs of the running container:
	```
	docker logs -f my-trf
	```
- Open an interactive shell in the container and verify the installation:
	```
	docker exec -it my-trf /bin/bash
	trf -v
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
