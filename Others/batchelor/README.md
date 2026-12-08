# Quick reference

- The official batchelor docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# batchelor | openEuler
Current batchelor docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Implements a variety of methods for batch correction of single-cell (RNA sequencing) data. This includes methods based on detecting mutually nearest neighbors, as well as several efficient variants of linear regression of the log-expression values. Functions are also provided to perform global rescaling to remove differences in depth between batches, and to perform a principal components analysis that is robust to differences in the numbers of cells across batches.

Learn more on [Bioconductor - batchelor](https://bioconductor.org/packages/release/bioc/html/batchelor.html).

# Supported tags and respective Dockerfile links
The tag of each batchelor docker image is consist of the version of batchelor and the version of basic image. The details are as follows
| Tags | Currently | Architectures |
|--|--|--|
|[1.30.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/batchelor/1.30.0/24.03-lts-sp4/Dockerfile) | batchelor 1.30.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/batchelor` image from docker

	```bash
	docker pull openeuler/batchelor:{Tag}
	```

- Start an interactive R container with batchelor available

	```bash
	docker run -it --name my-batchelor openeuler/batchelor:{Tag}
	```

- Run an R script that uses batchelor

	Create a file named `script.R`:

	```r
	library(batchelor)
	print(packageVersion("batchelor"))
	```

	Then run it with the current directory mounted:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/batchelor:{Tag} Rscript script.R
	```

- View container running logs

	```bash
	docker logs -f my-batchelor
	```

- To get an interactive shell

	```bash
	docker exec -it my-batchelor /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
