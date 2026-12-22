# Quick reference

- The official redroid-doc docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# redroid-doc | openEuler
Current redroid-doc docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

*redroid* (*Re*mote an*Droid*) is a GPU accelerated AIC (Android In Cloud) solution. You can boot many instances in Linux host (`Docker`, `podman`, `k8s` etc.). *redroid* supports both `arm64` and `amd64` architectures. *redroid* is suitable for Cloud Gaming, Virtualise Phones, Automation Test and more.

This image packages the upstream redroid-doc repository, including its documentation, deployment guides, Kubernetes manifests, debug helper script, and Android builder Dockerfile.

Learn more on [GitHub - remote-android/redroid-doc: redroid (Remote-Android) is a multi-arch, GPU enabled, Android in Cloud solution. Track issues / docs here](https://github.com/remote-android/redroid-doc).

# Supported tags and respective Dockerfile links
The tag of each `redroid-doc` docker image is consist of the version of `redroid-doc` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[eba9a48-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/redroid-doc/eba9a48/24.03-lts-sp4/Dockerfile) | redroid-doc eba9a48 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/redroid-doc` image from docker

	```bash
	docker pull openeuler/redroid-doc:{Tag}
	```

- View the documentation in the image

	```bash
	docker run --rm openeuler/redroid-doc:{Tag} cat README.md
	```

- Show the usage of the included debug helper script

	```bash
	docker run --rm openeuler/redroid-doc:{Tag} redroid-debug -h
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-redroid-doc openeuler/redroid-doc:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-redroid-doc
	```

- To get an interactive shell

	```bash
	docker exec -it my-redroid-doc bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
