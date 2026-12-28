# Quick reference

- The official simdjson docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

- Learn more on [The simdjson library](https://simdjson.org/).

# simdjson | openEuler
Current simdjson docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

JSON is everywhere on the Internet. Servers spend a *lot* of time parsing it. We need a fresh approach. The simdjson library uses commonly available SIMD instructions and microparallel algorithms to parse JSON 4x faster than RapidJSON and 25x faster than JSON for Modern C++.

# Supported tags and respective Dockerfile links
The tag of each `simdjson` docker image is consist of the version of `simdjson` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[5.5.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/simdjson/5.5.0/24.03-lts-sp4/Dockerfile) | simdjson 5.5.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[5.6.0-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/simdjson/5.6.0/24.03-lts-sp1/Dockerfile) | simdjson 5.6.0 on openEuler 24.03-LTS-SP1 | amd64, arm64 |
|[5.6.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/simdjson/5.6.0/24.03-lts-sp4/Dockerfile) | simdjson 5.6.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[5.6.0-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/simdjson/5.6.0/24.03-lts-sp3/Dockerfile) | simdjson 5.6.0 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[5.6.0-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/simdjson/5.6.0/22.03-lts-sp4/Dockerfile) | simdjson 5.6.0 on openEuler 22.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/simdjson` image from docker

	```bash
	docker pull openeuler/simdjson:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/simdjson:{Tag} bash
	```

- Quick start

	The Quick Start program below is taken from the upstream README. The image provides the installed `simdjson.h` header and `libsimdjson` shared library, so the program can be compiled directly against the installed library.

	quickstart.cpp

	```cpp
	#include <iostream>
	#include "simdjson.h"
	using namespace simdjson;
	int main(void) {
	    ondemand::parser parser;
	    padded_string json = padded_string::load("twitter.json");
	    ondemand::document tweets = parser.iterate(json);
	    std::cout << uint64_t(tweets["search_metadata"]["count"]) << " results." << std::endl;
	}
	```

	Create a sample `twitter.json` file, compile and run the program:

	```bash
	printf '{"search_metadata":{"count":100}}\n' > twitter.json
	g++ -std=c++17 -o quickstart quickstart.cpp -lsimdjson
	./quickstart
	```

	Expected output:

	```
	100 results.
	```

- Check the installed simdjson library version

	```bash
	pkg-config --modversion simdjson
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-simdjson openeuler/simdjson:{Tag} sleep infinity
	```

- Check container logs

	```bash
	docker logs my-simdjson
	```

- Exec into a running container

	```bash
	docker exec -it my-simdjson bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
