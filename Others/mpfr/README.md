# Quick reference

- The official GNU MPFR docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# GNU MPFR | openEuler
Current GNU MPFR docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The MPFR library is a C library for multiple-precision floating-point computations with correct rounding. MPFR is based on the GMP multiple-precision library.

Learn more on [The GNU MPFR Library](https://www.mpfr.org/).

# Supported tags and respective Dockerfile links
The tag of each `mpfr` docker image is consist of the version of `mpfr` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[4.2.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/mpfr/4.2.2/24.03-lts-sp4/Dockerfile) | mpfr 4.2.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/mpfr` image from docker

	```bash
	docker pull openeuler/mpfr:{Tag}
	```

- Check the installed MPFR library version

	```bash
	docker run --rm openeuler/mpfr:{Tag} pkg-config --modversion mpfr
	```

- Show the compiler and linker flags for the MPFR library

	```bash
	docker run --rm openeuler/mpfr:{Tag} pkg-config --cflags --libs mpfr
	```

- Compile and run a C program using MPFR

	Create a file named `example.c` in the current directory:

	```c
	#include <stdio.h>
	#include <mpfr.h>

	int main(void)
	{
	  mpfr_t a, b, c;
	  mpfr_init2(a, 256);
	  mpfr_init2(b, 256);
	  mpfr_init2(c, 256);
	  mpfr_set_ui(a, 2, MPFR_RNDN);
	  mpfr_sqrt(b, a, MPFR_RNDN);
	  mpfr_const_pi(c, MPFR_RNDN);
	  mpfr_printf("sqrt(2) = %.50Rf\n", b);
	  mpfr_printf("pi      = %.50Rf\n", c);
	  mpfr_clear(a);
	  mpfr_clear(b);
	  mpfr_clear(c);
	  return 0;
	}
	```

	Compile and run it with pkg-config inside the container:

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/mpfr:{Tag} \
	    sh -c 'gcc $(pkg-config --cflags mpfr) example.c -o example $(pkg-config --libs mpfr) && ./example'
	```

	Expected output:

	```
	sqrt(2) = 1.41421356237309504880168872420969807856967187537695
	pi      = 3.14159265358979323846264338327950288419716939937511
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-mpfr openeuler/mpfr:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-mpfr
	```

- To get an interactive shell

	```bash
	docker exec -it my-mpfr bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
