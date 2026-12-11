# Quick reference

- The official GDAL docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# GDAL | openEuler
Current GDAL docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

GDAL is an open source MIT licensed translator library for raster and vector geospatial data formats.

Learn more on [GDAL — GDAL documentation](https://gdal.org/).

# Supported tags and respective Dockerfile links
The tag of each `gdal` docker image is consist of the version of `gdal` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[3.13.4-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gdal/3.13.4/24.03-lts-sp4/Dockerfile) | GDAL 3.13.4 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/gdal` image from docker

	```bash
	docker pull openeuler/gdal:{Tag}
	```

- Check the installed GDAL version

	```bash
	docker run --rm openeuler/gdal:{Tag} gdalinfo --version
	```

- Convert a raster dataset from the current directory

	```bash
	docker run --rm -v "$(pwd)":/workspace -w /workspace openeuler/gdal:{Tag} gdal_translate input.tif output.png
	```

- Inspect a vector dataset from the current directory

	```bash
	docker run --rm -v "$(pwd)":/workspace -w /workspace openeuler/gdal:{Tag} ogrinfo -al -so input.geojson
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-gdal openeuler/gdal:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-gdal
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it my-gdal bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
