# Quick reference

- The official NWChem docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# NWChem | openEuler
Current NWChem docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

NWChem is actively developed by a consortium of developers and maintained by the Environmental Molecular Sciences Laboratory (EMSL), a US DOE Office of Science User Facility located at the Pacific Northwest National Laboratory (PNNL) in Washington State.

Learn more on [NWChem](https://nwchemgit.github.io/).

# Supported tags and respective Dockerfile links
The tag of each `nwchem` docker image is consist of the version of `nwchem` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[7.3.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/nwchem/7.3.1/24.03-lts-sp4/Dockerfile)| NWChem 7.3.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/nwchem` image from docker

	```bash
	docker pull openeuler/nwchem:{Tag}
	```

- Run NWChem with an input file

	NWChem reads its input from an `.nw` input file. Mount the working directory containing the input file at `/data`, then run:

	```bash
	docker run --rm -v $PWD:/data openeuler/nwchem:{Tag} h2o.nw
	```

- Run in parallel with MPI

	```bash
	docker run --rm --shm-size=1g -v $PWD:/data --entrypoint mpirun openeuler/nwchem:{Tag} -np 4 nwchem h2o.nw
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
