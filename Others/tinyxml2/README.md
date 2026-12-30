# Quick reference

- The official TinyXML-2 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# tinyxml2 | openEuler
Current TinyXML-2 docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

TinyXML-2 is a simple, small, efficient, C++ XML parser that can be easily integrated into other programs.

Learn more on [TinyXML-2: TinyXML-2](http://leethomason.github.io/tinyxml2/).

# Supported tags and respective Dockerfile links
The tag of each `tinyxml2` docker image is consist of the version of `tinyxml2` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[11.0.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/tinyxml2/11.0.0/24.03-lts-sp4/Dockerfile) | tinyxml2 11.0.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/tinyxml2` image from docker

	```bash
	docker pull openeuler/tinyxml2:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/tinyxml2:{Tag} bash
	```

- Example: compile and run a minimal TinyXML-2 program

	Create `example.cpp`:

	```cpp
	#include <cstdio>
	#include "tinyxml2.h"

	int main() {
	  tinyxml2::XMLDocument doc;
	  doc.Parse("<root><item>hello</item></root>");
	  const char* text = doc.FirstChildElement("root")->FirstChildElement("item")->GetText();
	  std::printf("%s\n", text);
	  return 0;
	}
	```

	Compile and run inside the container:

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/tinyxml2:{Tag} \
	  bash -c "g++ example.cpp -ltinyxml2 -o example && ./example"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-tinyxml2 openeuler/tinyxml2:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-tinyxml2
	```

- Open an interactive shell in a running container

	```bash
	docker exec -it my-tinyxml2 /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
