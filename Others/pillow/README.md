# Quick reference

- The official Pillow docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Pillow | openEuler
Current Pillow docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The Python Imaging Library adds image processing capabilities to your Python interpreter.

This library provides extensive file format support, an efficient internal representation, and fairly powerful image processing capabilities.

The core image library is designed for fast access to data stored in a few basic pixel formats. It should provide a solid foundation for a general image processing tool.

Learn more on [Pillow (PIL Fork) 13.0.0 documentation](https://pillow.readthedocs.io/).

# Supported tags and respective Dockerfile links
The tag of each `pillow` docker image is consist of the version of `Pillow` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[13.0.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/pillow/13.0.0/24.03-lts-sp4/Dockerfile) | Pillow 13.0.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/pillow` image from docker

	```bash
	docker pull openeuler/pillow:{Tag}
	```

- Display the installed Pillow version

	```bash
	docker run --rm openeuler/pillow:{Tag} python3 -c "import PIL; print(PIL.__version__)"
	```

- Create an image with Pillow in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/pillow:{Tag} python3 -c "from PIL import Image; Image.new('RGB', (128, 128), 'red').save('example.png')"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-pillow openeuler/pillow:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-pillow
	```

- To get an interactive shell

	```bash
	docker exec -it my-pillow bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
