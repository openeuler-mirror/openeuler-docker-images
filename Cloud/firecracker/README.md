# Quick reference

- The official Firecracker docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Firecracker | openEuler
Current Firecracker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Firecracker is an open source virtualization technology that is purpose-built for creating and managing secure, multi-tenant container and function-based services that provide serverless operational models. Firecracker runs workloads in lightweight virtual machines, called microVMs, which combine the security and isolation properties provided by hardware virtualization technology with the speed and flexibility of containers.

Learn more on [Firecracker](https://firecracker-microvm.io).

# Supported tags and respective Dockerfile links
The tag of each `firecracker` docker image is consist of the version of `firecracker` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.19.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Cloud/firecracker/1.19.0/24.03-lts-sp4/Dockerfile) | Firecracker 1.19.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.18.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Cloud/firecracker/1.18.0/24.03-lts-sp4/Dockerfile) | Firecracker 1.18.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/firecracker` image from docker

	```
	docker pull openeuler/firecracker:{Tag}
	```

- Check the installed Firecracker version

	```
	docker run --rm openeuler/firecracker:{Tag} firecracker --version
	```

- Start Firecracker with the API socket exposed inside the container

	Firecracker requires read/write access to `/dev/kvm`. In this example, the API socket is shared through a mounted directory:

	```
	docker run --rm --device /dev/kvm -v /tmp/firecracker:/tmp/firecracker \
	    openeuler/firecracker:{Tag} firecracker --api-sock /tmp/firecracker/firecracker.socket
	```

- Start a long-running container for exploration

	```
	docker run -d --name my-firecracker openeuler/firecracker:{Tag} sleep infinity
	```

- View the container logs

	```
	docker logs -f my-firecracker
	```

- To get an interactive shell

	```
	docker exec -it my-firecracker bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
