# Quick reference

- The official pypdf docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# pypdf | openEuler
Current pypdf docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

pypdf is a free and open-source pure-python PDF library capable of splitting, merging, cropping, and transforming the pages of PDF files. It can also add custom data, viewing options, and passwords to PDF files. pypdf can retrieve text and metadata from PDFs as well.

Learn more on [Welcome to pypdf — pypdf 7.4.2 documentation](https://pypdf.readthedocs.io/en/stable/).

# Supported tags and respective Dockerfile links

The tag of each `pypdf` docker image is consist of the version of `pypdf` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[7.4.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/pypdf/7.4.2/24.03-lts-sp4/Dockerfile) | pypdf 7.4.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[7.4.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/pypdf/7.4.1/24.03-lts-sp4/Dockerfile) | pypdf 7.4.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/pypdf` image from docker

	```bash
	docker pull openeuler/pypdf:{Tag}
	```

- Display the installed pypdf version

	```bash
	docker run --rm openeuler/pypdf:{Tag} python3 -c "import pypdf; print(pypdf.__version__)"
	```

- Use pypdf in a Python script from the current directory

	Create `example.py`:

	```python
	from pypdf import PdfReader

	reader = PdfReader("example.pdf")
	number_of_pages = len(reader.pages)
	page = reader.pages[0]
	text = page.extract_text()
	print(number_of_pages)
	print(text)
	```

	Run it in the container:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/pypdf:{Tag} python3 example.py
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-pypdf openeuler/pypdf:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-pypdf
	```

- To get an interactive shell

	```bash
	docker exec -it my-pypdf bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
