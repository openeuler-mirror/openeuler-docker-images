# Quick reference

- The official openpyxl docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# openpyxl | openEuler
Current openpyxl docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

openpyxl is a Python library to read/write Excel 2010 xlsx/xlsm/xltx/xltm files.

It was born from lack of existing library to read/write natively from Python the Office Open XML format.

All kudos to the PHPExcel team as openpyxl was initially based on PHPExcel.

Learn more on [openpyxl - A Python library to read/write Excel 2010 xlsx/xlsm files — openpyxl 3.1.3 documentation](https://openpyxl.readthedocs.io/en/stable/).

# Supported tags and respective Dockerfile links
The tag of each `openpyxl` docker image is consist of the version of `openpyxl` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[3.1.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/openpyxl/3.1.5/24.03-lts-sp4/Dockerfile) | openpyxl 3.1.5 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/openpyxl` image from docker

	```bash
	docker pull openeuler/openpyxl:{Tag}
	```

- Display the installed openpyxl version

	```bash
	docker run --rm openeuler/openpyxl:{Tag} python3 -c "import openpyxl; print(openpyxl.__version__)"
	```

- Create an Excel workbook in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/openpyxl:{Tag} python3 -c "
	from openpyxl import Workbook
	wb = Workbook()
	ws = wb.active
	ws['A1'] = 42
	ws.append([1, 2, 3])
	wb.save('sample.xlsx')
	"
	```

- Start a container in the background for interactive use

	```bash
	docker run -d --name my-openpyxl openeuler/openpyxl:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-openpyxl
	```

- To get an interactive shell

	```bash
	docker exec -it my-openpyxl python3
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
