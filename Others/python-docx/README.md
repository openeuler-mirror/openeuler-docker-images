# Quick reference

- The official python-docx docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# python-docx | openEuler

Current python-docx docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

python-docx is a Python library for reading, creating, and updating Microsoft Word 2007+ (.docx) files.

Learn more on [python-docx — python-docx 1.2.0 documentation](https://python-docx.readthedocs.io/en/latest/).

# Supported tags and respective Dockerfile links

The tag of each `python-docx` docker image is consist of the version of `python-docx` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.2.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/python-docx/1.2.0/24.03-lts-sp4/Dockerfile) | python-docx 1.2.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/python-docx` image from docker

	```bash
	docker pull openeuler/python-docx:{Tag}
	```

- Create and save a document in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/python-docx:{Tag} \
	    python3 -c 'from docx import Document; d = Document(); d.add_paragraph("Hello openEuler"); d.save("demo.docx")'
	```

- Read the paragraphs of an existing document in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/python-docx:{Tag} \
	    python3 -c 'from docx import Document; print([p.text for p in Document("demo.docx").paragraphs])'
	```

- Start an interactive container

	```bash
	docker run -it --name my-python-docx -v "$PWD":/workspace -w /workspace openeuler/python-docx:{Tag} python3
	```

- View the container logs

	```bash
	docker logs -f my-python-docx
	```

- To get an interactive shell

	```bash
	docker exec -it my-python-docx bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
