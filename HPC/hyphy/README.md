# Quick reference

- The official HyPhy docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# HyPhy | openEuler
HyPhy is an open-source software package for the analysis of genetic sequences using techniques in phylogenetics, molecular evolution, and machine learning. It features a complete graphical user interface (GUI) and a rich scripting language for limitless customization of analyses. Additionally, HyPhy features support for parallel computing environments (via message passing interface (MPI)) and it can be compiled as a shared library and called from other programming environments such as Python and R. HyPhy is the computational backbone powering datamonkey.org.

Learn more on [Home - HyPhy - Hypothesis Testing using Phylogenies](https://www.hyphy.org/).

# Supported tags and respective Dockerfile links
The tag of each `hyphy` docker image is consist of the version of `hyphy` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[2.5.104-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/hyphy/2.5.104/24.03-lts-sp4/Dockerfile)| HyPhy 2.5.104 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/hyphy` image from docker

	```bash
	docker pull openeuler/hyphy:{Tag}
	```

- Start a container to check the HyPhy version

	```bash
	docker run --rm openeuler/hyphy:{Tag} hyphy --version
	```

- Run an analysis on an alignment file

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/hyphy:{Tag} hyphy fel --alignment alignment.fa
	```

- Start HyPhy in interactive mode

	```bash
	docker run -it openeuler/hyphy:{Tag} hyphy -i
	```

- View the logs of a running container

	```bash
	docker logs <container>
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it <container> bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
