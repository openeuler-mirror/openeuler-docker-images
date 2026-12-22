# Quick reference

- The official SIMDe docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# simde | openEuler

Current SIMDe docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The SIMDe header-only library provides fast, portable implementations of SIMD intrinsics on hardware which doesn't natively support them, such as calling SSE functions on ARM. There is no performance penalty if the hardware supports the native implementation (e.g., SSE/AVX runs at full speed on x86, NEON on ARM, etc.).

Learn more on [SIMD Everywhere](https://github.com/simd-everywhere/simde).

# Supported tags and respective Dockerfile links

The tag of each `simde` docker image is consist of the version of SIMDe and the version of basic image. The details are as follows

| Tag                                                                                                                          | Currently                                | Architectures |
|------------------------------------------------------------------------------------------------------------------------------|------------------------------------------|---------------|
| [0.8.4-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/simde/0.8.4/24.03-lts-sp4/Dockerfile) | SIMDe 0.8.4 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/simde` image from docker

	```bash
	docker pull openeuler/simde:{Tag}
	```

- Run with an interactive shell

	You can start the container with an interactive shell to compile and run your own code using SIMDe.

	```bash
	docker run -it --rm --name my-simde openeuler/simde:{Tag} bash
	```

- Sample code

	test.c

	```c
	#include <simde/x86/sse2.h>
	#include <stdint.h>
	#include <stdio.h>

	int main(void) {
	  simde__m128i a = simde_mm_set1_epi32(1);
	  simde__m128i b = simde_mm_set1_epi32(2);
	  simde__m128i c = simde_mm_add_epi32(a, b);
	  int32_t out[4];
	  simde_mm_storeu_si128((simde__m128i*)out, c);
	  printf("%d %d %d %d\n", out[0], out[1], out[2], out[3]);
	  return 0;
	}
	```

- Compilation instructions

	Compile the program with the include path of the installed SIMDe headers:

	```bash
	gcc -I/usr/local/include test.c -o test_simde
	```

- Running the program

	```bash
	./test_simde
	```

	Expected output:

	```
	3 3 3 3
	```

- View the container running logs

	```bash
	docker logs -f my-simde
	```

- To get an interactive shell in the running container

	```bash
	docker exec -it my-simde /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
