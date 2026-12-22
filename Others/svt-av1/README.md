# Quick reference

- The official SVT-AV1 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# SVT-AV1 | openEuler

Current SVT-AV1 docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The Scalable Video Technology for AV1 (SVT-AV1 Encoder) is an AV1-compliant software encoder library. The work on the SVT-AV1 encoder targets the development of a production-quality AV1-encoder with performance levels applicable to a wide range of applications, from premium VOD to real-time and live encoding/transcoding.

Learn more on [GitHub - AOMediaCodec/SVT-AV1](https://github.com/AOMediaCodec/SVT-AV1).

# Supported tags and respective Dockerfile links

The tag of each `svt-av1` docker image is consist of the version of `svt-av1` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[4.3.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/svt-av1/4.3.1/24.03-lts-sp4/Dockerfile) | SVT-AV1 4.3.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/svt-av1` image from docker

	```bash
	docker pull openeuler/svt-av1:{Tag}
	```

- Display the SVT-AV1 version

	```bash
	docker run --rm openeuler/svt-av1:{Tag} SvtAv1EncApp --version
	```

- Encode a raw YUV input

	Place an input video such as `input.yuv` in the current directory. The encoded output is written as `output.ivf` in the same directory.

	```bash
	docker run --rm -v "$PWD":/workspace openeuler/svt-av1:{Tag} \
	    SvtAv1EncApp -i input.yuv -w 1920 -h 1080 --crf 30 --preset 11 -b output.ivf
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-svt-av1 openeuler/svt-av1:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-svt-av1
	```

- To get an interactive shell

	```bash
	docker exec -it my-svt-av1 bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
