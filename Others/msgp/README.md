# Quick reference

- The official msgp docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# msgp | openEuler
Current msgp docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

This is a code generation tool and serialization library for [MessagePack](https://msgpack.org/).

Learn more on [MessagePack: It's like JSON. but fast and small.](https://msgpack.org/).

# Supported tags and respective Dockerfile links
The tag of each `msgp` docker image is consist of the version of `msgp` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.6.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/msgp/1.6.5/24.03-lts-sp4/Dockerfile) | msgp 1.6.5 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/msgp` image from docker

	```bash
	docker pull openeuler/msgp:{Tag}
	```

- Generate MessagePack serialization methods for a Go source file

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/msgp:{Tag} msgp -file sample.go
	```

	By default this creates `sample_gen.go` with serialization methods and `sample_gen_test.go` with tests and benchmarks.

- Start a long-running container for exploration

	```bash
	docker run -d --name my-msgp openeuler/msgp:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-msgp
	```

- To get an interactive shell

	```bash
	docker exec -it my-msgp bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
