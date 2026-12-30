# Quick reference

- The official OpenBLAS docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# OpenBLAS | openEuler
Current OpenBLAS docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

OpenBLAS is an optimized BLAS (Basic Linear Algebra Subprograms) library based on GotoBLAS2 1.13 BSD version.

Learn more on [OpenBLAS : An optimized BLAS library](https://www.openmathlib.org/OpenBLAS/).

# Supported tags and respective Dockerfile links
The tag of each `openblas` docker image is consist of the version of `openblas` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [0.3.34-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/openblas/0.3.34/24.03-lts-sp4/Dockerfile) | OpenBLAS 0.3.34 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/openblas` image from docker

	```bash
	docker pull openeuler/openblas:{Tag}
	```

- Run an interactive container to build and run your own code against OpenBLAS

	```bash
	docker run -it --rm openeuler/openblas:{Tag} bash
	```

- Call the CBLAS interface

	test_cblas_dgemm.c
	```c
	#include <cblas.h>
	#include <stdio.h>

	int main()
	{
	  int i=0;
	  double A[6] = {1.0,2.0,1.0,-3.0,4.0,-1.0};
	  double B[6] = {1.0,2.0,1.0,-3.0,4.0,-1.0};
	  double C[9] = {.5,.5,.5,.5,.5,.5,.5,.5,.5};
	  cblas_dgemm(CblasColMajor, CblasNoTrans, CblasTrans,3,3,2,1,A, 3, B, 3,2,C,3);

	  for(i=0; i<9; i++)
	    printf("%lf ", C[i]);
	  printf("\n");
	}
	```

- Compile and run the CBLAS example

	```bash
	gcc -o test_cblas_open test_cblas_dgemm.c -I/usr/local/include -L/usr/local/lib -lopenblas -lpthread -lgfortran
	./test_cblas_open
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-openblas openeuler/openblas:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-openblas
	```

- To get an interactive shell

	```bash
	docker exec -it my-openblas bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
