# Quick reference

- The official GoogleTest docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# gtest | openEuler
Current GoogleTest docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Welcome to **GoogleTest**, Google's C++ test framework! This repository is a merger of the formerly separate GoogleTest and GoogleMock projects. These were so closely related that it makes sense to maintain and release them together.

Learn more on [GoogleTest User’s Guide | GoogleTest](https://google.github.io/googletest/).

# Supported tags and respective Dockerfile links
The tag of each `gtest` docker image is consist of the version of `gtest` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.18.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gtest/1.18.0/24.03-lts-sp4/Dockerfile) | gtest 1.18.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/gtest` image from docker

	```bash
	docker pull openeuler/gtest:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/gtest:{Tag} bash
	```

- Example: compile and run a minimal GoogleTest program

	Create a directory with `example_test.cc`:

	```cpp
	#include <gtest/gtest.h>

	TEST(ExampleTest, ArithmeticWorks) {
	  EXPECT_EQ(6 * 7, 42);
	}
	```

	Compile and run inside the container:

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/gtest:{Tag} \
	  bash -c "g++ -std=c++17 example_test.cc -lgtest -lgtest_main -pthread -o example_test && ./example_test"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-gtest openeuler/gtest:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-gtest
	```

- Open an interactive shell in a running container

	```bash
	docker exec -it my-gtest /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
