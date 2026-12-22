# Quick reference

- The official pciutils docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# pciutils | openEuler
Current pciutils docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The PCI Utilities package contains a library for portable access to PCI bus configuration registers and several utilities based on this library.

Learn more on [The PCI Utilities](https://mj.ucw.cz/sw/pciutils/).

# Supported tags and respective Dockerfile links
The tag of each `pciutils` docker image is consist of the version of `pciutils` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[3.15.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/pciutils/3.15.0/24.03-lts-sp4/Dockerfile) | pciutils 3.15.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/pciutils` image from docker

	```bash
	docker pull openeuler/pciutils:{Tag}
	```

- Check the installed pciutils version

	```bash
	docker run --rm openeuler/pciutils:{Tag} lspci --version
	```

- List PCI devices

	```bash
	docker run --rm openeuler/pciutils:{Tag} lspci -nn
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-pciutils openeuler/pciutils:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-pciutils
	```

- To get an interactive shell

	```bash
	docker exec -it my-pciutils bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
