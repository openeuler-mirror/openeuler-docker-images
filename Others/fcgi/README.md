# Quick reference

- The official fcgi docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# fcgi | openEuler
Current fcgi docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

FastCGI Developer's Kit

Copyright (c) 1996 Open Market, Inc.

This repository are a fork from the original fastcgi sdk from [FastCGI.com](https://fastcgi-archives.github.io/) that are now down, the new place of FastCGI.com are at https://fastcgi-archives.github.io/.

Learn more on [fcgi2](https://fastcgi-archives.github.io/fcgi2/).

# Supported tags and respective Dockerfile links
The tag of each `fcgi` docker image is consist of the version of `fcgi` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.4.11-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/fcgi/2.4.11/24.03-lts-sp4/Dockerfile) | fcgi 2.4.11 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/fcgi` image from docker

	```bash
	docker pull openeuler/fcgi:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/fcgi:{Tag} bash
	```

- Check the installed fcgi library version

	```bash
	pkg-config --modversion fcgi
	```

- Compile a FastCGI application

	Create a file named `echo.c` with the following content:
	```c
	#include <stdio.h>
	#include <stdlib.h>
	#include <fcgi_stdio.h>

	int main(void)
	{
	    while (FCGI_Accept() >= 0) {
	        printf("Content-type: text/html\r\n"
	               "\r\n"
	               "<title>FastCGI echo</title>"
	               "<h1>FastCGI echo</h1>\n");
	    }
	    return 0;
	}
	```

	Compile the program:
	```bash
	gcc echo.c -o echo $(pkg-config --cflags --libs fcgi)
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-fcgi openeuler/fcgi:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-fcgi
	```

- To get an interactive shell

	```bash
	docker exec -it my-fcgi bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
