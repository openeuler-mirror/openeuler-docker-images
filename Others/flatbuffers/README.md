# Quick reference

- The official flatbuffers docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# flatbuffers | openEuler
Current flatbuffers docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

FlatBuffers is a cross platform serialization library architected for maximum memory efficiency. It allows you to directly access serialized data without parsing/unpacking it first, while still having great forwards/backwards compatibility.

Learn more on [FlatBuffers Docs](https://flatbuffers.dev/).

# Supported tags and respective Dockerfile links
The tag of each `flatbuffers` docker image is consist of the version of `flatbuffers` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[26.12.11-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/flatbuffers/26.12.11/24.03-lts-sp4/Dockerfile) | flatbuffers 26.12.11 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/flatbuffers` image from docker

	```bash
	docker pull openeuler/flatbuffers:{Tag}
	```

- Check the installed flatc version

	```bash
	docker run --rm openeuler/flatbuffers:{Tag} flatc --version
	```

- Generate C++ code from a schema

	Create a `monster.fbs` file in the current directory:

	```fbs
	table Monster {
	  name:string;
	  health:int;
	}

	root_type Monster;
	```

	Generate C++ source code from the schema with the `flatc` compiler:

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/flatbuffers:{Tag} \
	    flatc --cpp monster.fbs
	```

	The generated file `monster_generated.h` is written to the current directory.

- Start a long-running container for exploration

	```bash
	docker run -d --name my-flatbuffers openeuler/flatbuffers:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-flatbuffers
	```

- To get an interactive shell

	```bash
	docker exec -it my-flatbuffers bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
