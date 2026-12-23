# Quick reference

- The official Tesseract OCR docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Tesseract | openEuler
Current Tesseract docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

This package contains an **OCR engine** - `libtesseract` and a **command line program** - `tesseract`.

Learn more on [Tesseract documentation | Tesseract OCR](https://tesseract-ocr.github.io/).

# Supported tags and respective Dockerfile links
The tag of each `tesseract` docker image is consist of the version of `tesseract` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[5.5.6-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/tesseract/5.5.6/24.03-lts-sp4/Dockerfile) | tesseract 5.5.6 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/tesseract` image from docker

	```bash
	docker pull openeuler/tesseract:{Tag}
	```

- Display the Tesseract version

	```bash
	docker run --rm openeuler/tesseract:{Tag} tesseract --version
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/tesseract:{Tag} bash
	```

- Recognize text in an image

	```bash
	docker run --rm -v /path/to/images:/data openeuler/tesseract:{Tag} tesseract /data/input.png stdout
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-tesseract openeuler/tesseract:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-tesseract
	```

- To get an interactive shell

	```bash
	docker exec -it my-tesseract bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
