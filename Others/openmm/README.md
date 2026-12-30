# Quick reference

- The official OpenMM docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# OpenMM | openEuler

Current OpenMM docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

OpenMM is a toolkit for molecular simulation. It can be used either as a stand-alone application for running simulations, or as a library you call from your own code. It provides a combination of extreme flexibility (through custom forces and integrators), openness, and high performance (especially on recent GPUs) that make it truly unique among simulation codes.

Learn more on [OpenMM](https://openmm.org/).

# Supported tags and respective Dockerfile links

The tag of each `openmm` docker image is consist of the version of `openmm` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [8.6.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/openmm/8.6.1/24.03-lts-sp4/Dockerfile) | OpenMM 8.6.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/openmm` image from docker

	```bash
	docker pull openeuler/openmm:{Tag}
	```

- Print the installed OpenMM version

	```bash
	docker run --rm openeuler/openmm:{Tag} python3 -c "from openmm import Platform; print(Platform.getOpenMMVersion())"
	```

- Verify the OpenMM installation

	```bash
	docker run --rm openeuler/openmm:{Tag} python3 -m openmm.testInstallation
	```

- Start an OpenMM container

	```bash
	docker run -dit --name my-openmm openeuler/openmm:{Tag} bash
	```

- View container running logs

	```bash
	docker logs -f my-openmm
	```

- To get an interactive shell

	```bash
	docker exec -it my-openmm /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
