# Quick reference

- The official FFTW docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# fftw | openEuler

Current FFTW docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

FFTW is a free collection of fast C routines for computing the Discrete Fourier Transform in one or more dimensions. It includes complex, real, symmetric, and parallel transforms, and can handle arbitrary array sizes efficiently. FFTW is typically faster than other publically-available FFT implementations, and is even competitive with vendor-tuned libraries.

Learn more on [FFTW Home Page](https://fftw.org/).

# Supported tags and respective Dockerfile links

The tag of each `fftw` docker image is consist of the version of FFTW and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [3.3.11-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/fftw/3.3.11/24.03-lts-sp4/Dockerfile) | FFTW 3.3.11 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/fftw` image from docker

	```bash
	docker pull openeuler/fftw:{Tag}
	```

- Run with an interactive shell

	You can start the container with an interactive shell to compile and run your own code using FFTW.

	```bash
	docker run -it --rm --name my-fftw openeuler/fftw:{Tag} bash
	```

- Sample code

	test.c

	```c
	#include <stdio.h>
	#include <fftw3.h>

	int main(void) {
	    const int n = 4;
	    fftw_complex *in = fftw_alloc_complex(n);
	    fftw_complex *out = fftw_alloc_complex(n);
	    fftw_plan p = fftw_plan_dft_1d(n, in, out, FFTW_FORWARD, FFTW_ESTIMATE);
	    for (int i = 0; i < n; i++) {
	        in[i][0] = 1.0;
	        in[i][1] = 0.0;
	    }
	    fftw_execute(p);
	    for (int i = 0; i < n; i++)
	        printf("%.1f%+.1fi\n", out[i][0], out[i][1]);
	    fftw_destroy_plan(p);
	    fftw_free(in);
	    fftw_free(out);
	    return 0;
	}
	```

- Compilation instructions

	Compile the program with the installed FFTW headers and library:

	```bash
	gcc test.c -lfftw3 -lm -o test_fftw
	```

- Running the program

	```bash
	./test_fftw
	```

	Expected output:

	```
	4.0+0.0i
	0.0+0.0i
	0.0+0.0i
	0.0+0.0i
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-fftw openeuler/fftw:{Tag} sleep infinity
	```

- View the container running logs

	```bash
	docker logs -f my-fftw
	```

- To get an interactive shell in the running container

	```bash
	docker exec -it my-fftw /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
