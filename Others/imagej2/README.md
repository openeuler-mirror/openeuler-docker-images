# Quick reference

- The official ImageJ2 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# ImageJ2 | openEuler
Current ImageJ2 docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

This is the repository for [ImageJ2](https://imagej.net/software/imagej2), a rewrite of the original [ImageJ](https://imagej.net/software/imagej) for multidimensional image data, with a focus on scientific imaging. Its central goal is to broaden the paradigm of ImageJ beyond the limitations of the original ImageJ application, to support a wider range of multidimensional scientific image data.

Learn more on [ImageJ2](https://imagej.net/software/imagej2).

# Supported tags and respective Dockerfile links
The tag of each `imagej2` docker image is consist of the version of `imagej2` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [2.18.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/imagej2/2.18.0/24.03-lts-sp4/Dockerfile) | ImageJ2 2.18.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/imagej2` image from docker

	```bash
	docker pull openeuler/imagej2:{Tag}
	```

- Run an ImageJ2 script headlessly

	```bash
	docker run --rm -v "$PWD":/data openeuler/imagej2:{Tag} --headless --run /data/script.py
	```

- Start an ImageJ2 container for exploration

	```bash
	docker run -d --name my-imagej2 --entrypoint sleep openeuler/imagej2:{Tag} infinity
	```

- View container running logs

	```bash
	docker logs -f my-imagej2
	```

- To get an interactive shell

	```bash
	docker exec -it my-imagej2 /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
