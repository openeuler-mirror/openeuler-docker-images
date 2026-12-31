# Quick reference

- The official {fmt} docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# fmt | openEuler
Current {fmt} docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

**{fmt}** is an open-source formatting library providing a fast and safe alternative to C stdio and C++ iostreams.

Learn more on [{fmt}](https://fmt.dev/).

# Supported tags and respective Dockerfile links
The tag of each `fmt` docker image is consist of the version of `fmt` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[12.2.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/fmt/12.2.1/24.03-lts-sp4/Dockerfile) | fmt 12.2.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/fmt` image from docker

	```bash
	docker pull openeuler/fmt:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/fmt:{Tag} bash
	```

- Example: compile and run a minimal {fmt} program

	Create a directory with `main.cc`:

	```cpp
	#include <fmt/base.h>

	int main() {
	  fmt::print("Hello, world!\n");
	}
	```

	Create a `CMakeLists.txt`:

	```cmake
	cmake_minimum_required(VERSION 3.16)
	project(fmt_example CXX)
	find_package(fmt REQUIRED)
	add_executable(fmt_example main.cc)
	target_link_libraries(fmt_example PRIVATE fmt::fmt)
	```

	Build and run inside the container:

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/fmt:{Tag} \
	  bash -c "cmake -S . -B build && cmake --build build && ./build/fmt_example"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-fmt openeuler/fmt:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-fmt
	```

- Open an interactive shell in a running container

	```bash
	docker exec -it my-fmt /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
