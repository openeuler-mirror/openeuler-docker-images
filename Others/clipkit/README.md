# Quick reference

- The official ClipKIT docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# ClipKIT | openEuler

Current ClipKIT docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

ClipKIT is a fast and flexible alignment trimming tool that keeps phylogenetically informative sites and removes others.

Learn more on [ClipKIT — Multiple sequence alignment trimming for phylogenetics](https://jlsteenwyk.com/ClipKIT/).

# Supported tags and respective Dockerfile links

The tag of each `clipkit` docker image is consist of the version of `clipkit` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.17.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/clipkit/2.17.0/24.03-lts-sp4/Dockerfile) | ClipKIT 2.17.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/clipkit` image from docker

	```bash
	docker pull openeuler/clipkit:{Tag}
	```

- Display the ClipKIT command line help

	```bash
	docker run --rm openeuler/clipkit:{Tag} clipkit --help
	```

- Trim an alignment in the current directory

	Place the multiple sequence alignment, for example `input.fa`, in the current directory and run:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/clipkit:{Tag} \
	    clipkit input.fa
	```

	By default the trimmed alignment is written to `input.fa.clipkit`. To choose a different output path, use `-o`:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/clipkit:{Tag} \
	    clipkit input.fa -o trimmed.fa
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-clipkit openeuler/clipkit:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-clipkit
	```

- To get an interactive shell

	```bash
	docker exec -it my-clipkit bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
