# Quick reference

- The official scikit-learn docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community)

# sklearn | openEuler

Current scikit-learn docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

**scikit-learn** is a Python module for machine learning built on top of SciPy and is distributed under the 3-Clause BSD license.

Learn more on [scikit-learn: machine learning in Python — scikit-learn 1.10.0 documentation](https://scikit-learn.org/stable/).

# Supported tags and respective Dockerfile links

The tag of each scikit-learn docker image is consist of the version of scikit-learn and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
|[1.10.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/sklearn/1.10.0/24.03-lts-sp4/Dockerfile)| scikit-learn 1.10.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.10.0-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/sklearn/1.10.0/24.03-lts-sp5/Dockerfile)| scikit-learn 1.10.0 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/sklearn` image from docker

	```bash
	docker pull openeuler/sklearn:{Tag}
	```

- Start a container

	```bash
	docker run -d --name my-sklearn -v /path/to/data:/data openeuler/sklearn:{Tag} sleep infinity
	```

- View container running logs

	```bash
	docker logs -f my-sklearn
	```

- To get an interactive shell

	```bash
	docker exec -it my-sklearn /bin/bash
	```

Verify the installation inside the container:

	```bash
	python3 -c "import importlib.metadata as m; print(m.version('scikit-learn'))"
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
