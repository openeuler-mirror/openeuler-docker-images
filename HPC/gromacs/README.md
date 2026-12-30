# Quick reference

- The official gromacs docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# gromacs | openEuler
Current gromacs container images are built on [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

A free and open-source software suite for high-performance molecular dynamics and output analysis.

Learn more on [Welcome to GROMACS — GROMACS webpage https://www.gromacs.org documentation](https://www.gromacs.org/).

# Supported tags and respective Dockerfile links
Each tag of gromacs container image consists of the version of GROMACS and the version of base image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2026.4-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/gromacs/2026.4/24.03-lts-sp4/Dockerfile) | GROMACS 2026.4 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
Here, users can select the `{Tag}` and container startup options by their requirements.

- Pull the `openeuler/gromacs` image from `hub.docker.com`
	```bash
	docker pull openeuler/gromacs:{Tag}
	```

- Run GROMACS to check the version
	```bash
	docker run --rm openeuler/gromacs:{Tag} gmx --version
	```

- Run a molecular dynamics simulation
	Mount the working directory containing the simulation input files, then run the simulation:
	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/gromacs:{Tag} gmx mdrun -deffnm md
	```

- Run in parallel with MPI
	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/gromacs:{Tag} mpirun -np 4 gmx_mpi mdrun -deffnm md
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
