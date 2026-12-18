# Quick reference

- The official TF-RMM docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# TF-RMM | openEuler
Current TF-RMM docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

TF-RMM (or simply RMM) is the Trusted Firmware Implementation of the Realm Management Monitor (RMM) Specification. The RMM is a software component that runs at Realm EL2 and forms part of a system which implements the Arm Confidential Compute Architecture (Arm CCA). Arm CCA is an architecture which provides Protected Execution Environments called Realms.

Learn more about TF-RMM on [TF-RMM](https://www.trustedfirmware.org/projects/tf-rmm/).

# Supported tags and respective Dockerfile links
The tag of each `tf-rmm` docker image is consist of the version of `tf-rmm` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[0.10.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/tf-rmm/0.10.0/24.03-lts-sp4/Dockerfile) | tf-rmm 0.10.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/tf-rmm` image from docker

	```bash
	docker pull openeuler/tf-rmm:{Tag}
	```

- Start a tf-rmm container

	```bash
	docker run -it --rm --name my-tf-rmm openeuler/tf-rmm:{Tag} /bin/bash
	```

- Verify the prebuilt TF-RMM firmware

	```bash
	ls -l /opt/tf-rmm/build/Release/rmm.img
	```

- Build TF-RMM from source with the bundled Arm GNU Toolchain

	```bash
	cmake -DRMM_CONFIG=fvp_defcfg -S /opt/tf-rmm -B /opt/tf-rmm/build
	cmake --build /opt/tf-rmm/build
	```

- View container running logs

	```bash
	docker logs -f my-tf-rmm
	```

- To get an interactive shell of a running container

	```bash
	docker exec -it my-tf-rmm /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
