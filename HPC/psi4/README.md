# Quick reference

- The official psi4 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# psi4 | openEuler
Current psi4 docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Psi4 is an open-source suite of *ab initio* quantum chemistry programs designed for efficient, high-accuracy simulations of molecular properties. We routinely perform computations with >2500 basis functions on multi-core machines.

With computationally demanding portions written in C++, exports of many C++ classes into Python via Pybind11, and a flexible Python driver, Psi4 strives to be friendly to both users and developers.

Learn more on [PSI4: Open-Source Quantum Chemistry](https://psicode.org/psi4manual/1.11.x/index.html).

# Supported tags and respective Dockerfile links
The tag of each `psi4` docker image is consist of the version of `psi4` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.11-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/psi4/1.11/24.03-lts-sp4/Dockerfile)| psi4 1.11 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/psi4` image from docker

	```bash
	docker pull openeuler/psi4:{Tag}
	```

- Start an interactive container

	```bash
	docker run -it --name my-psi4 openeuler/psi4:{Tag}
	```

- Run a Psi4 input file from the current directory

	```bash
	docker run --rm -v "$PWD":/workspace openeuler/psi4:{Tag} psi4 -i input.dat -o output.dat
	```

- Check the logs of the running container

	```bash
	docker logs -f my-psi4
	```

- Open an interactive shell inside the running container

	```bash
	docker exec -it my-psi4 bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
