# Quick reference

- The official libjpeg-turbo docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# libjpeg-turbo | openEuler

Current libjpeg-turbo docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

libjpeg-turbo is a JPEG image codec that uses SIMD instructions to accelerate baseline and progressive JPEG compression and decompression on systems with common CPU architectures. On such systems, libjpeg-turbo is generally 2-6x as fast as libjpeg, all else being equal. On other types of systems, libjpeg-turbo can still outperform libjpeg by a significant amount, by virtue of its highly-optimized Huffman coding routines. In many cases, the performance of libjpeg-turbo rivals that of proprietary high-speed JPEG codecs.

Learn more on [libjpeg-turbo | Main / libjpeg-turbo](https://libjpeg-turbo.org/).

# Supported tags and respective Dockerfile links

The tag of each `libjpeg-turbo` docker image is consist of the version of `libjpeg-turbo` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[3.2.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/libjpeg-turbo/3.2.2/24.03-lts-sp4/Dockerfile) | libjpeg-turbo 3.2.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/libjpeg-turbo` image from docker

	```bash
	docker pull openeuler/libjpeg-turbo:{Tag}
	```

- Display the installed libjpeg-turbo version

	```bash
	docker run --rm openeuler/libjpeg-turbo:{Tag} cjpeg -version
	```

- Compress an image to JPEG format

	Place an input image such as `input.png` in the current directory. The compressed JPEG file is written as `output.jpg` in the same directory.

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/libjpeg-turbo:{Tag} cjpeg -quality 85 -outfile output.jpg input.png
	```

- Decompress a JPEG image to PNG format

	Place an input JPEG file such as `input.jpg` in the current directory. The decompressed PNG file is written as `output.png` in the same directory.

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/libjpeg-turbo:{Tag} djpeg -png -outfile output.png input.jpg
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-libjpeg-turbo openeuler/libjpeg-turbo:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-libjpeg-turbo
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it my-libjpeg-turbo bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
