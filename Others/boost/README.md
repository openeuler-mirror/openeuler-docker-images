# Quick reference

- The official boost docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).
# boost | openEuler
Current boost docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The Boost project provides free peer-reviewed portable C++ source libraries.

We emphasize libraries that work well with the C++ Standard Library. Boost libraries are intended to be widely useful, and usable across a broad spectrum of applications. The Boost license encourages both commercial and non-commercial use and does not require attribution for binary use.

Learn more about Boost on [Boost C++ Homepage](https://www.boost.org/).

# Supported tags and respective Dockerfile links
The tag of each `boost` docker image is consist of the version of `boost` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.93.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/boost/1.93.0/24.03-lts-sp4/Dockerfile) | Boost 1.93.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/boost` image from docker

	```bash
	docker pull openeuler/boost:{Tag}
	```

- Run an interactive shell

	```bash
	docker run -it --rm --name my-boost openeuler/boost:{Tag} bash
	```

- Create a Boost C++ program

    Create a file named `boost_example.cpp` with the following content:

	```cpp
	#include <iostream>
	#include <boost/filesystem.hpp>
	#include <boost/version.hpp>

	int main() {
	    std::cout << "Boost " << BOOST_LIB_VERSION << std::endl;
	    boost::filesystem::path dir("/tmp/boost-example");
	    boost::filesystem::create_directories(dir);
	    std::cout << "Directory " << dir << " is ready" << std::endl;
	    return 0;
	}
	```

- Compile the program inside the container

	```bash
	docker run --rm -v $(pwd):/workspace openeuler/boost:{Tag} g++ -std=c++17 /workspace/boost_example.cpp -o /workspace/boost_example -lboost_filesystem -lboost_system
	```

- Run the compiled program

	```bash
	docker run --rm -v $(pwd):/workspace --name boost-test openeuler/boost:{Tag} /workspace/boost_example
	```

- Check the container logs

	```bash
	docker run -d --name boost-test -v $(pwd):/workspace openeuler/boost:{Tag} /workspace/boost_example
	docker logs boost-test
	```

- Open an interactive shell in a running container

	```bash
	docker exec -it my-boost /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
