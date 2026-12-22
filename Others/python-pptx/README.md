# Quick reference

- The official python-pptx docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Python-pptx | openEuler
Current Python-pptx docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

*python-pptx* is a Python library for creating, reading, and updating PowerPoint (.pptx)
files.

A typical use would be generating a PowerPoint presentation from dynamic content such as
a database query, analytics output, or a JSON payload, perhaps in response to an HTTP
request and downloading the generated PPTX file in response. It runs on any Python
capable platform, including macOS and Linux, and does not require the PowerPoint
application to be installed or licensed.

Learn more on [python-pptx — python-pptx 1.0.0 documentation](https://python-pptx.readthedocs.io/en/latest/).

# Supported tags and respective Dockerfile links
The tag of each `python-pptx` docker image is consist of the version of `python-pptx` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.0.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/python-pptx/1.0.2/24.03-lts-sp4/Dockerfile) | python-pptx 1.0.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/python-pptx` image from docker

	```bash
	docker pull openeuler/python-pptx:{Tag}
	```

- Display the installed python-pptx version

	```bash
	docker run --rm openeuler/python-pptx:{Tag} python3 -c "import pptx; print(pptx.__version__)"
	```

- Generate a PowerPoint presentation in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/python-pptx:{Tag} python3 -c "
	from pptx import Presentation
	prs = Presentation()
	title_slide_layout = prs.slide_layouts[0]
	slide = prs.slides.add_slide(title_slide_layout)
	title = slide.shapes.title
	subtitle = slide.placeholders[1]
	title.text = 'Hello, World!'
	subtitle.text = 'python-pptx was here!'
	prs.save('test.pptx')
	"
	```

- Start a container in the background for interactive use

	```bash
	docker run -d --name my-python-pptx openeuler/python-pptx:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-python-pptx
	```

- To get an interactive shell

	```bash
	docker exec -it my-python-pptx python3
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
