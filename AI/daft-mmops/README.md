# Quick reference

- The official daft-mmops docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Daft-mmops | openEuler

Current Daft-mmops docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

`daft-mmops` is a multimodal data processing operator library for Daft. It is intended for reusable text, image, audio, video, document, and cross-modal preprocessing, enrichment, model inference, and data annotation.

The current release runs on Daft and provides:

- a growing operator catalog under `mmops.operators`;
- `@mmops.row`, `@mmops.batch`, and `@mmops.operator` for developing operators;
- Python-scalar row processing and PyArrow-native batch processing;
- stateless/stateful and synchronous/asynchronous execution;
- Daft resource, concurrency, retry, and error-policy integration.

Learn more on [GitHub - daft-engine/daft-mmops](https://github.com/daft-engine/daft-mmops).

# Supported tags and respective Dockerfile links

The tag of each Daft-mmops docker image consists of the version and the version of the base image. The details are as follows.

| Tags | Currently | Architectures |
|--|--|--|
|[376a436-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/daft-mmops/376a436/24.03-lts-sp4/Dockerfile)| daft-mmops 376a436 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[f228e85-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/daft-mmops/f228e85/24.03-lts-sp4/Dockerfile)| daft-mmops f228e85 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/daft-mmops` image from docker

	```bash
	docker pull openeuler/daft-mmops:{Tag}
	```

- Start a daft-mmops container

	```bash
	docker run -dit --name my-daft-mmops openeuler/daft-mmops:{Tag} bash
	```

- View container running logs

	```bash
	docker logs -f my-daft-mmops
	```

- To get an interactive shell

	```bash
	docker exec -it my-daft-mmops /bin/bash
	```

- Verify daft-mmops installation

	```bash
	docker exec my-daft-mmops python3 -c "import mmops, daft, pyarrow; print(daft.__version__, pyarrow.__version__)"
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
