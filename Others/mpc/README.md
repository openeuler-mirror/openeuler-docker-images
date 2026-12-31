# Quick reference

- The official mpc docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# mpc | openEuler
Current mpc docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

GNU MPC is a C library for the arithmetic of complex numbers with arbitrarily high precision and correct rounding of the result. It extends the principles of the IEEE-754 standard for fixed precision real floating point numbers to complex numbers, providing well-defined semantics for every operation. At the same time, speed of operation at high precision is a major design goal.

Learn more on [Introduction — multiprecision.org](https://www.multiprecision.org/mpc/).

# Supported tags and respective Dockerfile links
The tag of each `mpc` docker image is consist of the version of `mpc` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.4.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/mpc/1.4.1/24.03-lts-sp4/Dockerfile) | mpc 1.4.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/mpc` image from docker

	```bash
	docker pull openeuler/mpc:{Tag}
	```

- Check the installed GNU MPC library version

	```bash
	docker run --rm openeuler/mpc:{Tag} pkg-config --modversion mpc
	```

- Show the compiler and linker flags for the GNU MPC library

	```bash
	docker run --rm openeuler/mpc:{Tag} pkg-config --cflags --libs mpc
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/mpc:{Tag} bash
	```

- Compile and run a C program using GNU MPC

	Create a file named `example.c` in the current directory:

	```c
	#include <stdio.h>
	#include <mpc.h>

	int main(void)
	{
	  mpc_t z, w, sum;

	  mpc_init2(z, 256);
	  mpc_init2(w, 256);
	  mpc_init2(sum, 256);

	  mpc_set_ui_ui(z, 1, 2, MPC_RNDNN);
	  mpc_set_ui_ui(w, 3, 4, MPC_RNDNN);
	  mpc_add(sum, z, w, MPC_RNDNN);

	  printf("%s\n", mpc_get_version());
	  mpc_out_str(stdout, 10, 0, sum, MPC_RNDNN);
	  printf("\n");

	  mpc_clear(z);
	  mpc_clear(w);
	  mpc_clear(sum);
	  return 0;
	}
	```

	Compile and run it with pkg-config inside the container:

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/mpc:{Tag} \
		sh -c 'gcc $(pkg-config --cflags mpc) example.c -o example $(pkg-config --libs mpc) && ./example'
	```

	Expected output:

	```
	1.4.1
	(4 6)
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-mpc openeuler/mpc:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-mpc
	```

- To get an interactive shell

	```bash
	docker exec -it my-mpc bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
