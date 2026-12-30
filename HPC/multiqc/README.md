# Quick reference

- The official multiqc container image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# multiqc | openEuler
Current multiqc docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

MultiQC is a tool to create a single report with interactive plots for multiple bioinformatics analyses across many samples.

Learn more on [MultiQC | Seqera](https://seqera.io/multiqc/).

# Supported tags and respective Dockerfile links
The tag of each multiqc container image is consist of the version of multiqc and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[1.35-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/multiqc/1.35/24.03-lts-sp4/Dockerfile)| MultiQC 1.35 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Pull the `openeuler/multiqc` image from `hub.docker.com`
	```
	docker pull openeuler/multiqc:{Tag}
	```
- Start a `multiqc` container
	```
	docker run -it --name my-multiqc openeuler/multiqc:{Tag}
	```
	Now, you can run MultiQC on your analysis directory according to the [MultiQC documentation](https://docs.seqera.io/multiqc/):
	```
	multiqc .
	```
- View the container logs
	```
	docker logs my-multiqc
	```
- Open a shell inside the running container
	```
	docker exec -it my-multiqc bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
