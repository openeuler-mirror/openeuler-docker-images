# Quick reference

- The official ZeroMQ docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# ZeroMQ | openEuler
Current ZeroMQ docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The ZeroMQ lightweight messaging kernel is a library which extends the standard socket interfaces with features traditionally provided by specialised messaging middleware products. ZeroMQ sockets provide an abstraction of asynchronous message queues, multiple messaging patterns, message filtering (subscriptions), seamless access to multiple transport protocols and more.

Learn more on [ZeroMQ](https://zeromq.org/).

# Supported tags and respective Dockerfile links
The tag of each `zeromq` docker image is consist of the version of `zeromq` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[4.3.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/zeromq/4.3.5/24.03-lts-sp4/Dockerfile) | zeromq 4.3.5 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/zeromq` image from docker

	```bash
	docker pull openeuler/zeromq:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/zeromq:{Tag} bash
	```

- Example: compile and run a minimal ZeroMQ program

	Create a file named `zmq_version.c`:

	```c
	#include <zmq.h>
	#include <stdio.h>

	int main(void) {
	    int major, minor, patch;
	    zmq_version(&major, &minor, &patch);
	    printf("ZeroMQ version: %d.%d.%d\n", major, minor, patch);
	    return 0;
	}
	```

	Compile and run inside the container:

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/zeromq:{Tag} \
	  bash -c "gcc zmq_version.c -lzmq -o zmq_version && ./zmq_version"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-zeromq openeuler/zeromq:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-zeromq
	```

- Open an interactive shell in a running container

	```bash
	docker exec -it my-zeromq /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
