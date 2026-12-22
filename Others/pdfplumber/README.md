# Quick reference

- The official pdfplumber docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# pdfplumber | openEuler

Current pdfplumber docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Plumb a PDF for detailed information about each text character, rectangle, and line. Plus: Table extraction and visual debugging.

Works best on machine-generated, rather than scanned, PDFs. Built on [`pdfminer.six`](https://github.com/goulu/pdfminer).

Learn more on [GitHub - jsvine/pdfplumber: Plumb a PDF for detailed information about each char, rectangle, line, et cetera — and easily extract text and tables.](https://github.com/jsvine/pdfplumber).

# Supported tags and respective Dockerfile links

The tag of each `pdfplumber` docker image is consist of the version of `pdfplumber` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[0.11.11-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/pdfplumber/0.11.11/24.03-lts-sp4/Dockerfile) | pdfplumber 0.11.11 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/pdfplumber` image from docker

	```bash
	docker pull openeuler/pdfplumber:{Tag}
	```

- Display the pdfplumber command line help

	```bash
	docker run --rm openeuler/pdfplumber:{Tag} pdfplumber --help
	```

- Extract information from a PDF in the current directory

	Place the PDF file, for example `background-checks.pdf`, in the current directory and run:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/pdfplumber:{Tag} \
	    pdfplumber background-checks.pdf > background-checks.csv
	```

	To output plain text instead, use `--format text`:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/pdfplumber:{Tag} \
	    pdfplumber background-checks.pdf --format text
	```

- Use the pdfplumber Python library

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/pdfplumber:{Tag} \
	    python3 -c 'import pdfplumber; pdf = pdfplumber.open("background-checks.pdf"); print(pdf.pages[0].extract_text()); pdf.close()'
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-pdfplumber openeuler/pdfplumber:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-pdfplumber
	```

- To get an interactive shell

	```bash
	docker exec -it my-pdfplumber bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
