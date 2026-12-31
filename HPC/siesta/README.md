# Quick reference

- The official SIESTA docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# SIESTA | openEuler
SIESTA is a program for efficient electronic structure calculations and ab initio molecular dynamics simulations of molecules and solids in the framework of Density-Functional Theory (DFT).

SIESTA's efficiency stems from the use of a basis set of strictly-localized atomic orbitals. A very important feature of the code is that its accuracy and cost can be tuned in a wide range, from quick exploratory calculations to highly accurate simulations matching the quality of other approaches, such as plane-wave methods.

SIESTA's performance advantage enables the treatment of systems with hundreds of atoms in modest hardware, scaling up to tens of thousands and more when deployed in supercomputers.

TranSiesta is now part of the SIESTA executable.

Learn more on [Siesta Home page](https://siesta-project.org/siesta/).

# Supported tags and respective Dockerfile links
The tag of each `siesta` docker image is consist of the version of `siesta` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[5.4.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/siesta/5.4.2/24.03-lts-sp4/Dockerfile)| SIESTA 5.4.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/siesta` image from docker

	```bash
	docker pull openeuler/siesta:{Tag}
	```

- Start a container to check the SIESTA version

	```bash
	docker run --rm openeuler/siesta:{Tag} siesta --version
	```

- Run a SIESTA calculation

	SIESTA reads its input from an `.fdf` input file. Mount the working directory containing the input file and the pseudopotentials, then run the calculation:

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/siesta:{Tag} siesta input.fdf
	```

- Run in parallel with MPI

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/siesta:{Tag} mpirun -np 4 siesta input.fdf
	```

	Where `4` is the number of MPI processes to be used.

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
