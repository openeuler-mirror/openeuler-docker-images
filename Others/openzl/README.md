# Quick reference

- The official openzl docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# openzl | openEuler
Current openzl docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

OpenZL delivers high compression ratios _while preserving high speed_, a level of performance that is out of reach for generic compressors.

OpenZL takes a description of your data and builds from it a specialized compressor optimized for your specific format.

OpenZL consists of a core library and tools to generate specialized compressors —
all compatible with a single universal decompressor.
It is designed for engineers that deal with large quantities of specialized datasets (like AI workloads for example) and require high speed for their processing pipelines.

Learn more on [OpenZL](https://openzl.org/).

# Supported tags and respective Dockerfile links
The tag of each `openzl` docker image is consist of the version of `openzl` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[0.3.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/openzl/0.3.0/24.03-lts-sp4/Dockerfile) | openzl 0.3.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/openzl` image from docker

	```bash
	docker pull openeuler/openzl:{Tag}
	```

- Show the `zli` CLI help

	```bash
	docker run --rm openeuler/openzl:{Tag} zli --help
	```

- List the built-in profiles

	```bash
	docker run --rm openeuler/openzl:{Tag} zli list-profiles
	```

- Compress and decompress a file

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/openzl:{Tag} zli compress --profile le-u64 sra0 --output sra0.zl
	docker run --rm -v "$(pwd)":/work -w /work openeuler/openzl:{Tag} zli decompress sra0.zl --output sra0.decompressed
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-openzl openeuler/openzl:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-openzl
	```

- To get an interactive shell

	```bash
	docker exec -it my-openzl bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
