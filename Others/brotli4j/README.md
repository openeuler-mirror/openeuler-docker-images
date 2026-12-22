# Quick reference

- The official Brotli4j docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Brotli4j | openEuler
Current Brotli4j docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Brotli4j provides Brotli compression and decompression for Java.

Learn more on [GitHub - hyperxpro/Brotli4j: Brotli4j provides Brotli compression and decompression for Java. · GitHub](https://github.com/hyperxpro/Brotli4j).

# Supported tags and respective Dockerfile links
The tag of each `brotli4j` docker image is consist of the version of `brotli4j` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [1.24.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/brotli4j/1.24.0/24.03-lts-sp4/Dockerfile) | Brotli4j 1.24.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/brotli4j` image from docker

	```bash
	docker pull openeuler/brotli4j:{Tag}
	```

- Run the built-in compression and decompression demo

	```bash
	docker run --rm openeuler/brotli4j:{Tag}
	```

- Use Brotli4j in your own Java program

	Create `Example.java`:

	```java
	import com.aayushatharva.brotli4j.Brotli4jLoader;
	import com.aayushatharva.brotli4j.decoder.Decoder;
	import com.aayushatharva.brotli4j.decoder.DecoderJNI;
	import com.aayushatharva.brotli4j.decoder.DirectDecompress;
	import com.aayushatharva.brotli4j.encoder.Encoder;

	public class Example {
	    public static void main(String[] args) throws Exception {
	        Brotli4jLoader.ensureAvailability();
	        byte[] compressed = Encoder.compress("Meow".getBytes());
	        DirectDecompress directDecompress = Decoder.decompress(compressed);
	        if (directDecompress.getResultStatus() == DecoderJNI.Status.DONE) {
	            System.out.println("Decompression Successful: " + new String(directDecompress.getDecompressedData()));
	        } else {
	            System.out.println("Some Error Occurred While Decompressing");
	        }
	    }
	}
	```

	Compile and run it with the libraries bundled under `/opt/brotli4j/lib`:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/brotli4j:{Tag} \
	    javac -cp "/opt/brotli4j/lib/*" -d . Example.java
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/brotli4j:{Tag} \
	    java -cp ".:/opt/brotli4j/lib/*" Example
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-brotli4j openeuler/brotli4j:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-brotli4j
	```

- To get an interactive shell

	```bash
	docker exec -it my-brotli4j bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
