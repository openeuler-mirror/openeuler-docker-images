# Quick reference

- The official Accelerated Container Image docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# accelerated-container-image | openEuler
Current Accelerated Container Image images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Accelerated Container Image is an open-source implementation of paper **["DADI: Block-Level Image Service for Agile and Elastic Application Deployment. USENIX ATC'20"](https://www.usenix.org/conference/atc20/presentation/li-huiba)**.

At the heart of the acceleration is overlaybd, which is a new remote image format based on block device. Overlaybd backstore provides a merged view of a sequence of block-based layers in userspace and outputs as a virtual blocks device through [TCMU](https://www.kernel.org/doc/Documentation/target/tcmu-design.txt).
It can be used for container acceleration by supporting fetching image data on-demand without downloading and unpacking the whole image before a container running. With overlaybd image format, we can cold start a container instantly.

Read more on [Accelerated Container Image](https://github.com/containerd/accelerated-container-image).

# Supported tags and respective Dockerfile links
The tag of each `accelerated-container-image` docker image is consist of the version of `accelerated-container-image` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.4.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Cloud/accelerated-container-image/1.4.5/24.03-lts-sp4/Dockerfile) | accelerated-container-image 1.4.5 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/accelerated-container-image` image from docker

	```
	docker pull openeuler/accelerated-container-image:{Tag}
	```

- Run the overlaybd convertor

	```
	docker run --rm openeuler/accelerated-container-image:{Tag} -r registry.hub.docker.com/library/redis -i 6.2.1 -o 6.2.1_obd_new
	```

- Run with an interactive shell

	```
	docker run -it --rm --entrypoint bash openeuler/accelerated-container-image:{Tag}
	```

- Start the overlaybd snapshotter

	```
	docker run -d --name my-overlaybd-snapshotter --privileged \
	  -v /run/overlaybd-snapshotter:/run/overlaybd-snapshotter \
	  -v /var/lib/containerd:/var/lib/containerd \
	  --entrypoint /opt/overlaybd/snapshotter/overlaybd-snapshotter \
	  openeuler/accelerated-container-image:{Tag}
	```
	The default snapshotter configuration file is `/etc/overlaybd-snapshotter/config.json`.

- View container logs

	```
	docker logs -f my-overlaybd-snapshotter
	```

- Execute commands in a running container

	```
	docker exec -it my-overlaybd-snapshotter /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
