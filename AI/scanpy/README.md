# Quick reference

- The official Scanpy docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community)

# Scanpy | openEuler

Current Scanpy docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Scanpy is a scalable toolkit for analyzing single-cell gene expression data built jointly with [anndata](https://anndata.scverse.org/). It includes preprocessing, visualization, clustering, trajectory inference and differential expression testing. The Python-based implementation efficiently deals with datasets of more than one million cells.

Learn more on [Scanpy – Single-Cell Analysis in Python](https://scanpy.scverse.org/).

# Supported tags and respective Dockerfile links

The tag of each scanpy docker image is consist of the version of scanpy and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
|[1.13.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/scanpy/1.13.1/24.03-lts-sp4/Dockerfile)| scanpy 1.13.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.13.1-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/scanpy/1.13.1/24.03-lts-sp5/Dockerfile)| scanpy 1.13.1 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/scanpy` image from docker

	```bash
	docker pull openeuler/scanpy:{Tag}
	```

- Start a container

	```bash
	docker run -d --name my-scanpy -v /path/to/data:/data openeuler/scanpy:{Tag} sleep infinity
	```

- View container running logs

	```bash
	docker logs -f my-scanpy
	```

- To get an interactive shell

	```bash
	docker exec -it my-scanpy /bin/bash
	```

Verify the installation inside the container:

	```bash
	python3 -c "import importlib.metadata as m; print(m.version('scanpy'))"
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
