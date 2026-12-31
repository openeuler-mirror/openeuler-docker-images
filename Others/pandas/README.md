# Quick reference

- The official pandas docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# pandas | openEuler
Current pandas docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

**pandas** is a Python package that provides fast, flexible, and expressive data structures designed to make working with "relational" or "labeled" data both easy and intuitive. It aims to be the fundamental high-level building block for doing practical, **real-world** data analysis in Python. Additionally, it has the broader goal of becoming **the most powerful and flexible open source data analysis/manipulation tool available in any language**. It is already well on its way towards this goal.

Learn more on [pandas - Python Data Analysis Library](https://pandas.pydata.org/).

# Supported tags and respective Dockerfile links
The tag of each `pandas` docker image is consist of the version of `pandas` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[3.1.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/pandas/3.1.2/24.03-lts-sp4/Dockerfile) | pandas 3.1.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/pandas` image from docker

	```bash
	docker pull openeuler/pandas:{Tag}
	```

- Display the installed pandas version

	```bash
	docker run --rm openeuler/pandas:{Tag} python3 -c "import pandas; print(pandas.__version__)"
	```

- Create a DataFrame and save it as CSV in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/pandas:{Tag} python3 -c "
	import pandas as pd
	df = pd.DataFrame({'a': [1, 2, 3], 'b': ['x', 'y', 'z']})
	df.to_csv('sample.csv', index=False)
	print(df)
	"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-pandas openeuler/pandas:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-pandas
	```

- To get an interactive shell

	```bash
	docker exec -it my-pandas python3
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
