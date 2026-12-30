# Quick reference

- The official wgrib2 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).
# wgrib2 | openEuler
Provides functionality for interacting with, reading, writing, and manipulating grib2 files, with a CMake build.

Learn more on [Climate Prediction Center - wgrib2: grib2 utility](https://www.cpc.ncep.noaa.gov/products/wesley/wgrib2/).

# Supported tags and respective Dockerfile links
The tag of each wgrib2 docker image is consist of the version of wgrib2 and the version of basic image. The details are as follows
| Tags | Currently |  Architectures|
|--|--|--|
|[3.8.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/wgrib2/3.8.0/24.03-lts-sp4/Dockerfile) | wgrib2 3.8.0 on openEuler 24.03-lts-sp4 | amd64, arm64 |

# Usage
To pull the wgrib2 image:

	```
	docker pull openeuler/wgrib2:{Tag}
	```

To run the wgrib2 command-line tool:

	```
	docker run --rm openeuler/wgrib2:{Tag} -version
	```

To inspect a GRIB2 file mounted into the container:

	```
	docker run --rm -v $(pwd):/data openeuler/wgrib2:{Tag} /data/sample.grib2
	```

To start a container for log inspection and command execution:

	```
	docker run -d --name my-wgrib2 openeuler/wgrib2:{Tag} sleep infinity
	```

Inspect the logs of a running wgrib2 container:

	```
	docker logs my-wgrib2
	```

Execute a command inside a running wgrib2 container:

	```
	docker exec -it my-wgrib2 wgrib2 -version
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
