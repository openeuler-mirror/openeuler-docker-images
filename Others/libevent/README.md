# Quick reference

- The official libevent docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# libevent | openEuler
Current libevent docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The libevent API provides a mechanism to execute a callback function when a specific event occurs on a file descriptor or after a timeout has been reached. Furthermore, libevent also support callbacks due to signals or regular timeouts.

libevent is meant to replace the event loop found in event driven network servers. An application just needs to call event_dispatch() and then add or remove events dynamically without having to change the event loop.

# Supported tags and respective Dockerfile links
The tag of each `libevent` docker image is consist of the version of `libevent` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [2.1.13-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/libevent/2.1.13/24.03-lts-sp4/Dockerfile) | libevent 2.1.13 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/libevent` image from docker

	```bash
	docker pull openeuler/libevent:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/libevent:{Tag} bash
	```

- View container logs

	```bash
	docker logs -f <container_id>
	```

- Execute commands in a running container

	```bash
	docker exec -it <container_id> bash
	```

- Sample code

	version.c
	```c
	#include <stdio.h>
	#include <event2/event.h>

	int main(void)
	{
		printf("libevent %s\n", event_get_version());
		return 0;
	}
	```

- Compilation Instructions

	Compile the program using GCC and pkg-config:
	```bash
	gcc version.c $(pkg-config --cflags --libs libevent) -o version
	```

- Running the Program

	```bash
	./version
	```

	Expected Output:
	```text
	libevent 2.1.13-stable
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
