# Quick reference

- The official PROJ docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# PROJ | openEuler
Current PROJ docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

PROJ is a generic coordinate transformation software, that transforms coordinates from one coordinate reference system (CRS) to another. This includes cartographic projections as well as geodetic transformations.

Learn more on [PROJ — PROJ 9.9.1 documentation](https://proj.org/).

# Supported tags and respective Dockerfile links
The tag of each `proj` docker image is consist of the version of `proj` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[9.9.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/proj/9.9.1/24.03-lts-sp4/Dockerfile) | PROJ 9.9.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/proj` image from docker

	```bash
	docker pull openeuler/proj:{Tag}
	```

- Transform coordinates from WGS 84 to UTM Zone 31N

	```bash
	echo "45N 2E" | docker run --rm -i openeuler/proj:{Tag} cs2cs EPSG:4326 EPSG:32631
	```

- Query information about a CRS

	```bash
	docker run --rm openeuler/proj:{Tag} projinfo EPSG:4326
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-proj openeuler/proj:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-proj
	```

- To get an interactive shell of a running container

	```bash
	docker exec -it my-proj bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
