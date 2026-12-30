# Quick reference

- The official Open MPI docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# openmpi | openEuler
Current Open MPI docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

[The Open MPI Project](https://www.open-mpi.org/) is an open source implementation of the [Message Passing Interface (MPI) specification](https://www.mpi-forum.org/docs/) that is developed and maintained by a consortium of academic, research, and industry partners. Open MPI is therefore able to combine the expertise, technologies, and resources from all across the High Performance Computing community in order to build the best MPI library available. Open MPI offers advantages for system and software vendors, application developers and computer science researchers.

Learn more on [Open MPI: Open Source High Performance Computing](https://www.open-mpi.org/).

# Supported tags and respective Dockerfile links
The tag of each `openmpi` docker image is consist of the version of `openmpi` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [5.0.11-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/openmpi/5.0.11/24.03-lts-sp4/Dockerfile) | Open MPI 5.0.11 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/openmpi` image from docker

	```bash
	docker pull openeuler/openmpi:{Tag}
	```

- Start an Open MPI instance

	```bash
	docker run -dit --name my-openmpi openeuler/openmpi:{Tag} bash
	```

- View the logs of the container

	```bash
	docker logs my-openmpi
	```

- Enter the running container

	```bash
	docker exec -it my-openmpi bash
	```

- Verify the Open MPI installation

	```bash
	mpirun --version
	```

- Launch an MPI application

	```bash
	mpirun -n 2 mpi-hello-world
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
