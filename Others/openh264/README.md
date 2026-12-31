# Quick reference

- The official openh264 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# openh264 | openEuler
Current openh264 docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

OpenH264 is a codec library which supports H.264 encoding and decoding. It is suitable for use in real time applications such as WebRTC.

Learn more on [OpenH264](http://www.openh264.org/).

# Supported tags and respective Dockerfile links
The tag of each `openh264` docker image is consist of the version of `openh264` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.7.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/openh264/2.7.0/24.03-lts-sp4/Dockerfile) | openh264 2.7.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/openh264` image from docker

	```bash
	docker pull openeuler/openh264:{Tag}
	```

- Show the encoder help

	```bash
	docker run --rm openeuler/openh264:{Tag} h264enc -h
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-openh264 openeuler/openh264:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-openh264
	```

- To get an interactive shell

	```bash
	docker exec -it my-openh264 bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
