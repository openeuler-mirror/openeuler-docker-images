# Quick reference

- The official metapod docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# metapod | openEuler
Current metapod docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Implements a variety of methods for combining p-values in differential analyses of genome-scale datasets. Functions can combine p-values across different tests in the same analysis (e.g., genomic windows in ChIP-seq, exons in RNA-seq) or for corresponding tests across separate analyses (e.g., replicated comparisons, effect of different treatment conditions). Support is provided for handling log-transformed input p-values, missing values and weighting where appropriate.

Learn more on [Bioconductor - metapod](https://bioconductor.org/packages/release/bioc/html/metapod.html).

# Supported tags and respective Dockerfile links
The tag of each metapod docker image is consist of the version of metapod and the version of basic image. The details are as follows
| Tags | Currently | Architectures |
|--|--|--|
|[1.22.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/metapod/1.22.0/24.03-lts-sp4/Dockerfile) | metapod 1.22.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/metapod` image from docker

	```bash
	docker pull openeuler/metapod:{Tag}
	```

- Start an interactive R container with metapod available

	```bash
	docker run -it --name my-metapod openeuler/metapod:{Tag}
	```

- Run an R script that uses metapod

	Create a file named `script.R`:

	```r
	library(metapod)
	print(packageVersion("metapod"))
	```

	Then run it with the current directory mounted:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/metapod:{Tag} Rscript script.R
	```

- View container running logs

	```bash
	docker logs -f my-metapod
	```

- To get an interactive shell

	```bash
	docker exec -it my-metapod /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
