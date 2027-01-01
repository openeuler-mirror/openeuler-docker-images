# Quick reference

- The official LevelDB docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# LevelDB | openEuler
Current LevelDB docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

LevelDB is a fast key-value storage library written at Google that provides an ordered mapping from string keys to string values.

Learn more on [LevelDB](https://github.com/google/leveldb).

# Supported tags and respective Dockerfile links
The tag of each `leveldb` docker image is consist of the version of `leveldb` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.23-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Database/leveldb/1.23/24.03-lts-sp4/Dockerfile) | leveldb 1.23 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.23-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Database/leveldb/1.23/24.03-lts-sp5/Dockerfile) | leveldb 1.23 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/leveldb` image from docker

	```bash
	docker pull openeuler/leveldb:{Tag}
	```

- Compile a program against the installed LevelDB library

	Create a file named `leveldb_example.cpp` with the following content:

	```cpp
	#include <cassert>
	#include <string>
	#include <leveldb/db.h>

	int main() {
	    leveldb::DB* db;
	    leveldb::Options options;
	    options.create_if_missing = true;
	    leveldb::Status status = leveldb::DB::Open(options, "/tmp/testdb", &db);
	    assert(status.ok());

	    const std::string key = "hello";
	    const std::string value = "openEuler";
	    status = db->Put(leveldb::WriteOptions(), key, value);
	    assert(status.ok());

	    std::string result;
	    status = db->Get(leveldb::ReadOptions(), key, &result);
	    assert(status.ok() && result == value);

	    delete db;
	    return 0;
	}
	```

	Then compile and run it inside the container:

	```bash
	docker run --rm -v $(pwd):/workspace openeuler/leveldb:{Tag} \
	    g++ -std=c++11 -O2 /workspace/leveldb_example.cpp -o /workspace/leveldb_example \
	    -lleveldb -lpthread
	```

	```bash
	docker run --rm -v $(pwd):/workspace openeuler/leveldb:{Tag} /workspace/leveldb_example
	```

- View container logs

	```bash
	docker logs -f my-leveldb
	```

- Open an interactive shell

	```bash
	docker run -it --rm openeuler/leveldb:{Tag} bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
