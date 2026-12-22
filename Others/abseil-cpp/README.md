# Quick reference

- The official Abseil C++ library docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# abseil-cpp | openEuler
Current Abseil C++ library docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The repository contains the Abseil C++ library code. Abseil is an open-source collection of C++ code (compliant to C++17) designed to augment the C++ standard library.

Abseil is an open-source collection of C++ library code designed to augment the C++ standard library. The Abseil library code is collected from Google's own C++ code base, has been extensively tested and used in production, and is the same code we depend on in our daily coding lives.

Learn more on [abseil / abseil.io](https://abseil.io/).

# Supported tags and respective Dockerfile links
The tag of each `abseil-cpp` docker image is consist of the version of `abseil-cpp` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[20260817.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/abseil-cpp/20260817.0/24.03-lts-sp4/Dockerfile) | abseil-cpp 20260817.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/abseil-cpp` image from docker

	```bash
	docker pull openeuler/abseil-cpp:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/abseil-cpp:{Tag} bash
	```

- Example: compile and run a minimal Abseil program

	Create a directory with `main.cc`:

	```cpp
	#include <iostream>
	#include <string>
	#include <vector>
	#include "absl/strings/str_join.h"

	int main() {
	  std::vector<std::string> v = {"foo", "bar", "baz"};
	  std::string s = absl::StrJoin(v, "-");
	  std::cout << "Joined string: " << s << "\n";
	  return 0;
	}
	```

	Create a `CMakeLists.txt`:

	```cmake
	cmake_minimum_required(VERSION 3.16)
	project(absl_example CXX)
	set(CMAKE_CXX_STANDARD 17)
	find_package(absl REQUIRED)
	add_executable(absl_example main.cc)
	target_link_libraries(absl_example absl::strings)
	```

	Build and run inside the container:

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/abseil-cpp:{Tag} \
	  bash -c "cmake -S . -B build && cmake --build build && ./build/absl_example"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-abseil-cpp openeuler/abseil-cpp:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-abseil-cpp
	```

- Open an interactive shell in a running container

	```bash
	docker exec -it my-abseil-cpp /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
