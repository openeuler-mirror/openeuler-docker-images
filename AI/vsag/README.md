# Quick reference

- The official vsag docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).
# VSAG | openEuler
VSAG is a vector indexing library used for similarity search. The indexing algorithm allows users to search through various sizes of vector sets, especially those that cannot fit in memory. The library also provides methods for generating parameters based on vector dimensions and data scale, allowing developers to use it without understanding the algorithm’s principles. VSAG is written in C++ and provides a Python wrapper package called [pyvsag](https://pypi.org/project/pyvsag/) and a Node.js/TypeScript binding package called `vsag`.

Learn more on [VSAG — High-performance vector indexing library](https://vsag.io/).

# Supported tags and respective Dockerfile links
The tag of each vsag docker image is consist of the version of vsag and the version of basic image. The details are as follows
| Tags | Currently |  Architectures|
|--|--|--|
|[1.1.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/vsag/1.1.0/24.03-lts-sp4/Dockerfile) | vsag 1.1.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.1.0-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/vsag/1.1.0/24.03-lts-sp5/Dockerfile) | vsag 1.1.0 on openEuler 24.03-lts-sp5 | amd64, arm64 |


# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/vsag` image from docker

	```bash
	docker pull openeuler/vsag:{Tag}
	```

- Start a vsag container

	```bash
	docker run -it --name my-vsag openeuler/vsag:{Tag}
	```

- Container startup options

	| Option | Description |
	|--|--|
	| `--name my-vsag` | Names the container `my-vsag`. |
	| `-it` | Starts the container in interactive mode with a terminal (bash). |
	| `openeuler/vsag:{Tag}` | Specifies the Docker image to run, replace `{Tag}` with the specific version or tag of the `openeuler/vsag` image you want to use. |

- Verify VSAG installation

	```bash
	docker run --rm openeuler/vsag:{Tag} python3 -c "import pyvsag; print(pyvsag.__version__)"
	```

- View container running logs

	```bash
	docker logs -f my-vsag
	```

- To get an interactive shell

	```bash
	docker exec -it my-vsag /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
