# Quick reference

- The official PLUMED docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# PLUMED | openEuler

Current PLUMED docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

PLUMED is an open-source, community-developed library that provides a wide range of different methods, which include: enhanced-sampling algorithms, free-energy methods and tools to analyze the vast amounts of data produced by molecular dynamics (MD) simulations. These techniques can be used in combination with a large toolbox of collective variables that describe complex processes in physics, chemistry, material science, and biology. PLUMED works together with some of the most popular MD engines, such as ACEMD, Amber, DL_POLY, GROMACS, LAMMPS, NAMD, OpenMM, DFTB+, ABIN, CP2K, i-PI, PINY-MD, and Quantum Espresso.

Learn more on [What is PLUMED? | plumed by plumed](https://www.plumed.org/).

# Supported tags and respective Dockerfile links

The tag of each `plumed` docker image is consist of the version of `plumed` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [2.10.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/plumed/2.10.3/24.03-lts-sp4/Dockerfile) | PLUMED 2.10.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/plumed` image from docker

	```bash
	docker pull openeuler/plumed:{Tag}
	```

- Print the PLUMED version

	```bash
	docker run --rm openeuler/plumed:{Tag} plumed info --version
	```

- Display the PLUMED command line help

	```bash
	docker run --rm openeuler/plumed:{Tag} plumed --help
	```

- Start a PLUMED container

	```bash
	docker run -dit --name my-plumed openeuler/plumed:{Tag} bash
	```

- View container running logs

	```bash
	docker logs -f my-plumed
	```

- To get an interactive shell

	```bash
	docker exec -it my-plumed /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
