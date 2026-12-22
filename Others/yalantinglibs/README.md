# Quick reference

- The official yaLanTingLibs docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# yalantinglibs | openEuler
Current yalantinglibs docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

yaLanTingLibs is a collection of modern c++ util libraries, now it contains struct_pack, struct_json, struct_xml, struct_yaml, struct_pb, easylog, coro_rpc, coro_io, coro_http and async_simple, more and more cool libraries will be added into yaLanTingLibs in the future.

The target of yaLanTingLibs: provide very easy and high performance modern C++ libraries for developers, it can help to quickly build high performance applications.

Learn more on [Quick Start | yalantinglibs](https://alibaba.github.io/yalantinglibs/).

# Supported tags and respective Dockerfile links
The tag of each `yalantinglibs` docker image is consist of the version of `yalantinglibs` and the version of basic image. The details are as follows

| Tag                                                                                                                              | Currently                                      | Architectures |
|----------------------------------------------------------------------------------------------------------------------------------|------------------------------------------------|---------------|
| [2.0.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/yalantinglibs/2.0.1/24.03-lts-sp4/Dockerfile) | yaLanTingLibs 2.0.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/yalantinglibs` image from docker

	```bash
	docker pull openeuler/yalantinglibs:{Tag}
	```

- Run with an interactive shell

	You can start the container with an interactive shell to compile and run your own code using yaLanTingLibs.

	```bash
	docker run -it --rm --name my-yalantinglibs openeuler/yalantinglibs:{Tag} bash
	```

- Sample code

	test.cpp
	```cpp
	#include <iostream>
	#include <vector>
	#include <ylt/struct_pack.hpp>

	struct person {
	  int64_t id;
	  std::string name;
	  int age;
	  double salary;
	};

	int main() {
	  person person1{.id = 1, .name = "hello struct pack", .age = 20, .salary = 1024.42};
	  std::vector<char> buffer = struct_pack::serialize(person1);
	  auto person2 = struct_pack::deserialize<person>(buffer);
	  if (!person2) {
	    return 1;
	  }
	  std::cout << person2.value().id << " " << person2.value().name << " "
	            << person2.value().age << " " << person2.value().salary << std::endl;
	  return 0;
	}
	```

- Compilation instructions

	Compile the program with C++20 and thread support:

	```bash
	g++ -std=c++20 -I/usr/local/include test.cpp -pthread -ldl -o test_ylt
	```

- Running the program

	```bash
	./test_ylt
	```

	Expected output:

	```
	1 hello struct pack 20 1024.42
	```

- Check the container logs

	```bash
	docker logs -f my-yalantinglibs
	```

- To get an interactive shell in the running container

	```bash
	docker exec -it my-yalantinglibs /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
