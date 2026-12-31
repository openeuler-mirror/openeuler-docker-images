# Quick reference

- The official libavif docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# libavif | openEuler

Current libavif docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

This library aims to be a friendly, portable C implementation of the AV1 Image File Format, as described here: <https://aomediacodec.github.io/av1-avif/>. It can encode and decode all AV1 supported YUV formats and bit depths (with alpha). In addition to the library, encoder and decoder command line tools are also provided (`avifenc` and `avifdec`).

Learn more on [AV1 Image File Format (AVIF)](https://aomediacodec.github.io/av1-avif/).

# Supported tags and respective Dockerfile links

The tag of each `libavif` docker image is consist of the version of `libavif` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.4.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/libavif/1.4.2/24.03-lts-sp4/Dockerfile) | libavif 1.4.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/libavif` image from docker

	```bash
	docker pull openeuler/libavif:{Tag}
	```

- Display the libavif version

	```bash
	docker run --rm openeuler/libavif:{Tag} avifenc --version
	```

- Encode an image to AVIF format

	Place an input image such as `input.png` in the current directory. The encoded output is written as `output.avif` in the same directory.

	```bash
	docker run --rm -v "$PWD":/workspace openeuler/libavif:{Tag} \
	    avifenc -q 75 /workspace/input.png /workspace/output.avif
	```

- Decode an AVIF image to PNG format

	The decoded output is written as `decoded.png` in the same directory.

	```bash
	docker run --rm -v "$PWD":/workspace openeuler/libavif:{Tag} \
	    avifdec /workspace/output.avif /workspace/decoded.png
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-libavif openeuler/libavif:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-libavif
	```

- To get an interactive shell

	```bash
	docker exec -it my-libavif bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
