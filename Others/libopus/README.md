# Quick reference

- The official libopus docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# libopus | openEuler
Current libopus docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Opus is a codec for interactive speech and audio transmission over the Internet.

Learn more on [Opus Codec](https://opus-codec.org/).

# Supported tags and respective Dockerfile links
The tag of each `libopus` docker image is consist of the version of `libopus` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.6.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/libopus/1.6.1/24.03-lts-sp4/Dockerfile) | libopus 1.6.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/libopus` image from docker

	```bash
	docker pull openeuler/libopus:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/libopus:{Tag} bash
	```

- Check the installed libopus version

	```bash
	docker run --rm openeuler/libopus:{Tag} pkg-config --modversion opus
	```

- Compile and run a C program using libopus

	Create a file named `example.c` in the current directory:

	```c
	#include <stdio.h>
	#include <string.h>
	#include <opus.h>

	int main(void)
	{
	  int error;
	  OpusEncoder *enc = opus_encoder_create(48000, 1, OPUS_APPLICATION_AUDIO, &error);
	  if (enc == NULL || error != OPUS_OK)
	  {
	    fprintf(stderr, "encoder error: %s\n", opus_strerror(error));
	    return 1;
	  }

	  OpusDecoder *dec = opus_decoder_create(48000, 1, &error);
	  if (dec == NULL || error != OPUS_OK)
	  {
	    fprintf(stderr, "decoder error: %s\n", opus_strerror(error));
	    opus_encoder_destroy(enc);
	    return 2;
	  }

	  opus_int16 pcm[960];
	  memset(pcm, 0, sizeof(pcm));

	  unsigned char packet[4000];
	  opus_int32 len = opus_encode(enc, pcm, 960, packet, sizeof(packet));
	  if (len < 0)
	  {
	    fprintf(stderr, "encode error: %s\n", opus_strerror(len));
	    opus_decoder_destroy(dec);
	    opus_encoder_destroy(enc);
	    return 3;
	  }

	  opus_int16 decoded[960];
	  int samples = opus_decode(dec, packet, len, decoded, 960, 0);
	  if (samples < 0)
	  {
	    fprintf(stderr, "decode error: %s\n", opus_strerror(samples));
	    opus_decoder_destroy(dec);
	    opus_encoder_destroy(enc);
	    return 4;
	  }

	  printf("decoded=%d samples\n", samples);

	  opus_decoder_destroy(dec);
	  opus_encoder_destroy(enc);
	  return 0;
	}
	```

	Compile and run it with pkg-config inside the container:

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/libopus:{Tag} \
	    sh -c 'gcc $(pkg-config --cflags opus) example.c -o example $(pkg-config --libs opus) && ./example'
	```

	Expected output:

	```
	decoded=960 samples
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-libopus openeuler/libopus:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-libopus
	```

- To get an interactive shell

	```bash
	docker exec -it my-libopus bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
