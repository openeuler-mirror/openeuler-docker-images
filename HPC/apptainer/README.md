# Quick reference

- The official Apptainer docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Apptainer | openEuler

Apptainer is an open source container platform designed to be simple, fast, and secure. Many container platforms are available, but Apptainer is designed for ease-of-use on shared systems and in high performance computing (HPC) environments. It features:

- An immutable single-file container image format, supporting cryptographic signatures and encryption.
- Integration over isolation by default. Easily make use of GPUs, high speed networks, parallel filesystems on a cluster or server.
- Mobility of compute. The single file SIF container format is easy to transport and share.
- A simple, effective security model. You are the same user inside a container as outside, and cannot gain additional privilege on the host system by default.

Apptainer is open source software, distributed under the BSD License.

Apptainer was formerly known as Singularity and is now [a part of the Linux Foundation](https://apptainer.org/news/community-announcement-20211130).

Learn more on [Apptainer - Portable, Reproducible Containers](https://apptainer.org/).

# Supported tags and respective Dockerfile links
The tag of each `apptainer` docker image is consist of the version of `apptainer` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.6.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/apptainer/1.6.1/24.03-lts-sp4/Dockerfile)| Apptainer 1.6.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/apptainer` image from docker

	```bash
	docker pull openeuler/apptainer:{Tag}
	```

- Start an interactive container

	```bash
	docker run -it --name my-apptainer openeuler/apptainer:{Tag}
	```

- Verify the installation inside the container

	```bash
	apptainer --version
	```

- Check the logs of the running container

	```bash
	docker logs -f my-apptainer
	```

- Open an interactive shell inside the running container

	```bash
	docker exec -it my-apptainer bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
