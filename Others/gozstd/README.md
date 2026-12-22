# Quick reference

- The official gozstd docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# gozstd | openEuler
Current gozstd docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

gozstd - go wrapper for zstd

Learn more on [Zstandard - Real-time data compression algorithm](https://meta.github.io/zstd/).

# Supported tags and respective Dockerfile links
The tag of each `gozstd` docker image is consist of the version of `gozstd` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.28.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gozstd/1.28.1/24.03-lts-sp4/Dockerfile) | gozstd 1.28.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/gozstd` image from docker

	```bash
	docker pull openeuler/gozstd:{Tag}
	```

- Check the installed gozstd version

	```bash
	docker run --rm openeuler/gozstd:{Tag} cat /usr/local/share/gozstd/VERSION
	```

- Run with an interactive shell and compile a program against gozstd

	```bash
	docker run -it --rm openeuler/gozstd:{Tag} bash
	```

	Inside the container, create a module that uses the installed gozstd source and run the example:

	```bash
	mkdir -p /tmp/demo && cd /tmp/demo
	cat > go.mod <<'EOF'
	module example.com/demo

	go 1.24

	require github.com/valyala/gozstd v1.28.1

	replace github.com/valyala/gozstd => /usr/local/src/gozstd
	EOF
	cat > main.go <<'EOF'
	package main

	import (
		"fmt"

		"github.com/valyala/gozstd"
	)

	func main() {
		data := []byte("hello gozstd")
		compressed := gozstd.Compress(nil, data)
		decompressed, err := gozstd.Decompress(nil, compressed)
		if err != nil {
			panic(err)
		}
		fmt.Println(string(decompressed))
	}
	EOF
	go run .
	```

	The expected output is:

	```bash
	hello gozstd
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-gozstd openeuler/gozstd:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-gozstd
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it my-gozstd bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
