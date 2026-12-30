# Quick reference

- The official ISA-L docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# ISA-L | openEuler
Current ISA-L docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

ISA-L is a collection of optimized low-level functions targeting storage applications. ISA-L includes:
* Erasure codes - Fast block Reed-Solomon type erasure codes for any encode/decode matrix in GF(2^8).
* CRC - Fast implementations of cyclic redundancy check. Six different polynomials supported.
* Raid - calculate and operate on XOR and P+Q parity found in common RAID implementations.
* Compression - Fast deflate-compatible data compression.
* De-compression - Fast inflate-compatible data compression.
* igzip - A command line application like gzip, accelerated with ISA-L.

Learn more on [GitHub - intel/isa-l: Intelligent Storage Acceleration Library · GitHub](https://github.com/intel/isa-l).

# Supported tags and respective Dockerfile links
The tag of each `isa-l` docker image is consist of the version of `isa-l` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [2.32.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/isa-l/2.32.1/24.03-lts-sp4/Dockerfile) | ISA-L 2.32.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/isa-l` image from docker

	```bash
	docker pull openeuler/isa-l:{Tag}
	```

- Show the igzip version

	```bash
	docker run --rm openeuler/isa-l:{Tag} igzip --version
	```

- Compress and decompress a file with igzip

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/isa-l:{Tag} sh -c 'igzip -c input.txt > input.txt.gz && igzip -d -c input.txt.gz > output.txt'
	```

- Compile and run a C program against ISA-L

	Create a file named `example.c`:
	```c
	#include <stdio.h>
	#include <string.h>
	#include <isa-l.h>

	int main(void)
	{
	    const char *data = "123456789";
	    uint32_t crc = crc32_ieee(0, (const unsigned char *)data, strlen(data));
	    printf("crc32_ieee(\"%s\") = 0x%08x\n", data, crc);
	    return 0;
	}
	```

	Compile the program:
	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/isa-l:{Tag} gcc example.c -o example -lisal
	```

	Run the program:
	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/isa-l:{Tag} ./example
	```

	Expected output:
	```
	crc32_ieee("123456789") = 0xcbf43926
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/isa-l:{Tag} bash
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-isa-l openeuler/isa-l:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-isa-l
	```

- Enter an interactive shell in the running container

	```bash
	docker exec -it my-isa-l bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
