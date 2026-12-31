# Quick reference

- The official relion container image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# relion | openEuler
Current relion container images are built on [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

RELION (for REgularised LIkelihood OptimisatioN) is a stand-alone computer program for Maximum A Posteriori refinement of (multiple) 3D reconstructions or 2D class averages in cryo-electron microscopy. It is developed in the research group of Sjors Scheres at the MRC Laboratory of Molecular Biology.

Learn more on [RELION — RELION documentation](https://relion.readthedocs.io/en/release-5.0/).

# Supported tags and respective Dockerfile links
Each tag of relion container image consists of the version of RELION and the version of base image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[5.1.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/relion/5.1.1/24.03-lts-sp4/Dockerfile) | RELION 5.1.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[5.0.1-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/relion/5.0.1/24.03-lts-sp3/Dockerfile) | RELION 5.0.1 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[5.0.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/relion/5.0.1/24.03-lts-sp4/Dockerfile) | RELION 5.0.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[5.0.1-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/relion/5.0.1/22.03-lts-sp4/Dockerfile) | RELION 5.0.1 on openEuler 22.03-LTS-SP4 | amd64, arm64 |

# Usage
Here, users can select the `{Tag}` and container startup options by their requirements.

- Pull the `openeuler/relion` image from `hub.docker.com`
	```bash
	docker pull openeuler/relion:{Tag}
	```

- Start an interactive RELION container with a working directory mounted
	```bash
	docker run -it --name my-relion -v $PWD:/workspace -w /workspace openeuler/relion:{Tag}
	```

- Check the RELION version
	```bash
	docker run --rm openeuler/relion:{Tag} relion_refine --version
	```

- Run RELION in parallel with MPI
	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/relion:{Tag} mpirun -np 4 relion_refine_mpi --version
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
