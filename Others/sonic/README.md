# Quick reference

- The official Sonic docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Sonic | openEuler
Current Sonic docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

A blazingly fast JSON serializing & deserializing library, accelerated by JIT (just-in-time compiling) and SIMD (single-instruction-multiple-data).

This image bundles the Go toolchain together with the Sonic source code in `/opt/sonic` and its cached Go modules in `/go/pkg/mod`, so Sonic applications can be built and run inside the container.

# Supported tags and respective Dockerfile links
The tag of each `sonic` docker image is consist of the version of `sonic` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.16.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/sonic/1.16.0/24.03-lts-sp4/Dockerfile) | sonic 1.16.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/sonic` image from docker

	```bash
	docker pull openeuler/sonic:{Tag}
	```

- Start a long-running container with the current directory mounted at `/workspace`

	```bash
	docker run -dit --name my-sonic -v "$(pwd)":/workspace -w /workspace openeuler/sonic:{Tag} bash
	```

- Write a sample program to `/workspace/sonic-demo/main.go`

	```go
	package main

	import (
		"fmt"

		"github.com/bytedance/sonic"
	)

	func main() {
		data, err := sonic.Marshal(map[string]string{"hello": "sonic"})
		if err != nil {
			panic(err)
		}
		fmt.Println(string(data))
	}
	```

- Build and run the sample program inside the container

	```bash
	docker exec -it my-sonic bash -c 'cd /workspace/sonic-demo && go mod init sonic-demo && go mod edit -require=github.com/bytedance/sonic@v1.16.0 && go mod edit -replace=github.com/bytedance/sonic=/opt/sonic && go mod tidy && go run .'
	```

	Expected output:

	```text
	{"hello":"sonic"}
	```

- View the container logs

	```bash
	docker logs -f my-sonic
	```

- To get an interactive shell

	```bash
	docker exec -it my-sonic /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
