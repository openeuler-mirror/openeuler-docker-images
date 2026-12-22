# Quick reference

- The official libsndfile docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# libsndfile | openEuler
Current libsndfile docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

libsndfile is a C library for reading and writing files containing sampled audio data.

Learn more on [The libsndfile Home Page](https://libsndfile.github.io/libsndfile/).

# Supported tags and respective Dockerfile links
The tag of each `libsndfile` docker image is consist of the version of `libsndfile` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.2.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/libsndfile/1.2.2/24.03-lts-sp4/Dockerfile) | libsndfile 1.2.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/libsndfile` image from docker

	```bash
	docker pull openeuler/libsndfile:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/libsndfile:{Tag} bash
	```

- Check the installed libsndfile version

	```bash
	docker run --rm openeuler/libsndfile:{Tag} pkg-config --modversion sndfile
	```

- Compile and run a C program using libsndfile

	Create a file named `example.c` in the current directory:

	```c
	#include <stdio.h>
	#include <sndfile.h>

	int main(void)
	{
	  SF_INFO info;
	  SNDFILE *file;
	  short data[100];
	  sf_count_t frames;

	  info.format = 0;
	  file = sf_open("example.wav", SFM_READ, &info);
	  if (file == NULL)
	  {
	    fprintf(stderr, "%s\n", sf_strerror(NULL));
	    return 1;
	  }

	  printf("rate=%d channels=%d frames=%lld\n",
	         info.samplerate, info.channels, (long long) info.frames);
	  frames = sf_readf_short(file, data, 100);
	  sf_close(file);
	  return frames > 0 ? 0 : 1;
	}
	```

	Compile and run it with pkg-config inside the container:

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/libsndfile:{Tag} \
	    sh -c 'gcc $(pkg-config --cflags sndfile) example.c -o example $(pkg-config --libs sndfile)'
	```

- Show information about an audio file with `sndfile-info`

	```bash
	docker run --rm -v "$(pwd)":/work openeuler/libsndfile:{Tag} sndfile-info /work/example.wav
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-libsndfile openeuler/libsndfile:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-libsndfile
	```

- To get an interactive shell

	```bash
	docker exec -it my-libsndfile bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
