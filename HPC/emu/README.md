# Quick reference

- The official Emu docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# emu | openEuler

Emu is a relative abundance estimator for 16S genomic sequences. The method is optimized for error-prone full-length reads, but can also be utilized for short-read data.

Learn more on [Emu](https://github.com/treangenlab/emu).

# Supported tags and respective Dockerfile links

The tag of each `emu` docker image is consist of the version of `emu` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
| [3.6.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/emu/3.6.2/24.03-lts-sp4/Dockerfile) | Emu 3.6.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

Here, users can select the corresponding `{Tag}` by requirements.

- Pull the `openeuler/emu` image from DockerHub:

	```bash
	docker pull openeuler/emu:{Tag}
	```

- Start an interactive Emu container:

	```bash
	docker run -it --name my-emu openeuler/emu:{Tag}
	```

- View the logs of the running container:

	```bash
	docker logs my-emu
	```

- Open an interactive shell inside the running container:

	```bash
	docker exec -it my-emu bash
	```

- Verify the Emu installation inside the container:

	```bash
	emu --version
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
