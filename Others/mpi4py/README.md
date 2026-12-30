# Quick reference

- The official mpi4py docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# mpi4py | openEuler
Current mpi4py docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

This package provides Python bindings for the Message Passing Interface (MPI) standard. It is implemented on top of the MPI specification and exposes an API which grounds on the standard MPI-2 C++ bindings.

Learn more on [MPI for Python — MPI for Python 4.1.2 documentation](https://mpi4py.readthedocs.io/en/stable/).

# Supported tags and respective Dockerfile links
The tag of each `mpi4py` docker image is consist of the version of `mpi4py` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[4.1.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/mpi4py/4.1.2/24.03-lts-sp4/Dockerfile) | mpi4py 4.1.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/mpi4py` image from docker

	```bash
	docker pull openeuler/mpi4py:{Tag}
	```

- Check the installed mpi4py version

	```bash
	docker run --rm openeuler/mpi4py:{Tag} python3 -c "import mpi4py; print(mpi4py.__version__)"
	```

- Run an MPI program with Open MPI

	```bash
	docker run --rm openeuler/mpi4py:{Tag} mpiexec --allow-run-as-root -n 2 python3 -c "from mpi4py import MPI; comm = MPI.COMM_WORLD; print('rank', comm.Get_rank(), 'of', comm.Get_size())"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-mpi4py openeuler/mpi4py:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-mpi4py
	```

- To get an interactive shell

	```bash
	docker exec -it my-mpi4py bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
