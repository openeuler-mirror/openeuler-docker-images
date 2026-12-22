# Quick reference

- The official PyMuPDF docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# PyMuPDF | openEuler
Current PyMuPDF docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The PDF engine behind over 50 million monthly downloads, powering AI pipelines worldwide.

PyMuPDF is a layout-aware document engine for AI and a feature-rich Python toolkit for extracting, rendering and editing PDFs and other documents. Since version 2.0, its ML-based layout analysis turns PDFs and Office files into high-quality Markdown for RAG and agents, running fast on CPU and grounding every result to its source page.

Learn more on [PyMuPDF | Layout-aware document engine for AI and a feature-rich Python toolkit](https://pymupdf.io).

# Supported tags and respective Dockerfile links
The tag of each `pymupdf` docker image is consist of the version of `PyMuPDF` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[2.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/pymupdf/2.3/24.03-lts-sp4/Dockerfile) | PyMuPDF 2.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/pymupdf` image from docker

	```bash
	docker pull openeuler/pymupdf:{Tag}
	```

- Review the installed PyMuPDF configuration

	After installation, run the `pymupdf-config` command:

	```bash
	docker run --rm openeuler/pymupdf:{Tag} pymupdf-config
	```

- Run with an interactive shell

	You can also start the container with an interactive shell to use PyMuPDF.
	```bash
	docker run -it --rm openeuler/pymupdf:{Tag} bash
	```

- Quick start: Extract text

	```python
	import pymupdf

	doc = pymupdf.open("document.pdf")
	for page in doc:
	    print(page.get_text())
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-pymupdf openeuler/pymupdf:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-pymupdf
	```

- To get an interactive shell

	```bash
	docker exec -it my-pymupdf bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
