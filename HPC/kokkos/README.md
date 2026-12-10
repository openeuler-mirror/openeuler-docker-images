# Quick reference

- The official Kokkos docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Kokkos | openEuler
Kokkos Core implements a programming model in C++ for writing performance portable applications targeting all major HPC platforms. For that purpose it provides abstractions for both parallel execution of code and data management. Kokkos is designed to target complex node architectures with N-level memory hierarchies and multiple types of execution resources. It currently can use CUDA, HIP, SYCL, HPX, OpenMP and C++ threads as backend programming models with several other backends in development.

Kokkos Core is part of the Kokkos C++ Performance Portability Programming Ecosystem.

Learn more on [Kokkos - Performance Portability Ecosystem](https://kokkos.org).

# Supported tags and respective Dockerfile links
The tag of each `kokkos` docker image is consist of the version of `kokkos` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[5.3.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/kokkos/5.3.1/24.03-lts-sp4/Dockerfile)| Kokkos 5.3.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/kokkos` image from docker

	```bash
	docker pull openeuler/kokkos:{Tag}
	```

- Start an interactive container

	```bash
	docker run -it --name my-kokkos openeuler/kokkos:{Tag}
	```

- Build a program against the installed Kokkos

	Kokkos is installed under `/usr/local`. A project can locate it with `find_package(Kokkos REQUIRED)` and build with CMake:

	```bash
	cmake -S . -B build -DCMAKE_PREFIX_PATH=/usr/local
	cmake --build build -j"$(nproc)"
	./build/hello_world
	```

- Check the logs of the running container

	```bash
	docker logs -f my-kokkos
	```

- Open an interactive shell inside the running container

	```bash
	docker exec -it my-kokkos bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
