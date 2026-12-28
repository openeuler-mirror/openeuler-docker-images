# Quick reference

- The official RepeatScout docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# RepeatScout | openEuler
Current RepeatScout docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

RepeatScout is a software tool for the de novo identication of repetitive element families in DNA sequences.

Learn more on [RepeatScout](https://github.com/Dfam-consortium/RepeatScout).

# Supported tags and respective Dockerfile links
The tag of each `repeatscout` docker image is consist of the version of `repeatscout` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.0.7-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/repeatscout/1.0.7/24.03-lts-sp4/Dockerfile) | RepeatScout 1.0.7 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/repeatscout` image from docker

	```bash
	docker pull openeuler/repeatscout:{Tag}
	```

- Show the RepeatScout version and command line parameters

	```bash
	docker run --rm openeuler/repeatscout:{Tag} RepeatScout --h
	```

- Show the build_lmer_table version and command line parameters

	```bash
	docker run --rm openeuler/repeatscout:{Tag} build_lmer_table --h
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-repeatscout openeuler/repeatscout:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-repeatscout
	```

- To get an interactive shell

	```bash
	docker exec -it my-repeatscout bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
