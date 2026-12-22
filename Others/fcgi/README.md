# Quick reference

- The official FastCGI Developer's Kit (fcgi) docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# fcgi | openEuler
Current fcgi docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

FastCGI Developer's Kit. This repository are a fork from the original fastcgi sdk from [FastCGI.com](https://fastcgi-archives.github.io/) that are now down, the new place of FastCGI.com are at https://fastcgi-archives.github.io/.

Learn more on [FastCGI.com Archives](https://fastcgi-archives.github.io/).

# Supported tags and respective Dockerfile links
The tag of each `fcgi` docker image is consist of the version of `fcgi` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[2.4.11-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/fcgi/2.4.11/24.03-lts-sp4/Dockerfile) | fcgi 2.4.11 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[2.4.9-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/fcgi/2.4.9/24.03-lts-sp4/Dockerfile) | fcgi 2.4.9 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/fcgi` image from docker

	```bash
	docker pull openeuler/fcgi:{Tag}
	```

- Check the installed fcgi version

	```bash
	docker run --rm openeuler/fcgi:{Tag} pkg-config --modversion fcgi
	```

- Compile and run a program linked against libfcgi

	Create a file named `hello.c` in the current directory:

	```c
	#include <fcgiapp.h>
	#include <stdio.h>

	int main(void)
	{
	    FCGX_Request request;

	    if (FCGX_Init() != 0) {
	        return 1;
	    }
	    if (FCGX_InitRequest(&request, 0, 0) != 0) {
	        return 1;
	    }
	    while (FCGX_Accept_r(&request) >= 0) {
	        FCGX_FPrintF(request.out,
	            "Content-Type: text/plain\r\n\r\nHello, FastCGI!\n");
	        FCGX_Finish_r(&request);
	    }
	    return 0;
	}
	```

	Compile it inside the container:

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/fcgi:{Tag} \
	    sh -c 'gcc hello.c -o hello $(pkg-config --cflags --libs fcgi)'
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
