# Quick reference

- The official monocle docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# monocle | openEuler
Current monocle docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Monocle performs differential expression and time-series analysis for single-cell expression experiments. It orders individual cells according to progress through a biological process, without knowing ahead of time which genes define progress through that process. Monocle also performs differential expression analysis, clustering, visualization, and other useful tasks on single cell expression data. It is designed to work with RNA-Seq and qPCR data, but could be used with other types as well.

Learn more on [Bioconductor - monocle](https://bioconductor.org/packages/release/bioc/html/monocle.html).

# Supported tags and respective Dockerfile links
The tag of each monocle docker image is consist of the version of monocle and the version of basic image. The details are as follows
| Tags | Currently | Architectures |
|--|--|--|
|[2.42.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/monocle/2.42.0/24.03-lts-sp4/Dockerfile) | monocle 2.42.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/monocle` image from docker

	```bash
	docker pull openeuler/monocle:{Tag}
	```

- Start an interactive R container with monocle available

	```bash
	docker run -it --name my-monocle openeuler/monocle:{Tag}
	```

- Run an R script that uses monocle

	Create a file named `script.R`:

	```r
	library(monocle)
	print(packageVersion("monocle"))
	```

	Then run it with the current directory mounted:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/monocle:{Tag} Rscript script.R
	```

- View container running logs

	```bash
	docker logs -f my-monocle
	```

- To get an interactive shell

	```bash
	docker exec -it my-monocle /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
