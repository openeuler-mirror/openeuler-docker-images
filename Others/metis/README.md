# Quick reference

- The official METIS docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# METIS | openEuler
Current METIS docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

METIS is a set of serial programs for partitioning graphs, partitioning finite element meshes, and producing fill reducing orderings for sparse matrices. The algorithms implemented in METIS are based on the multilevel recursive-bisection, multilevel k-way, and multi-constraint partitioning schemes developed in our lab.

Learn more on [KarypisLab/METIS](https://github.com/KarypisLab/METIS).

# Supported tags and respective Dockerfile links
The tag of each METIS docker image is consist of the version of METIS and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[5.2.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/metis/5.2.1/24.03-lts-sp4/Dockerfile) | METIS 5.2.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/metis` image from docker

	```bash
	docker pull openeuler/metis:{Tag}
	```

- Run the gpmetis help command

	```bash
	docker run --rm openeuler/metis:{Tag} gpmetis -help
	```

- Partition a graph file

	Place a graph file such as `graph.txt` in the current directory. The output partition file is written to the same directory.

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/metis:{Tag} \
	    gpmetis graph.txt 4
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-metis openeuler/metis:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-metis
	```

- Open an interactive shell in a running container

	```bash
	docker exec -it my-metis /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
