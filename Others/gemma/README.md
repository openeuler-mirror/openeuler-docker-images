# Quick reference

- The official GEMMA docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# gemma | openEuler

Current gemma docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

GEMMA is a software toolkit for fast application of linear mixed models (LMMs) and related models to genome-wide association studies (GWAS) and other large-scale data sets.

Learn more on [GitHub - genetics-statistics/GEMMA: Genome-wide Efficient Mixed Model Association](https://github.com/genetics-statistics/GEMMA).

# Supported tags and respective Dockerfile links

The tag of each `gemma` docker image is consist of the version of `gemma` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.0.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gemma/1.0.0/24.03-lts-sp4/Dockerfile) | gemma 1.0.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.0.1-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gemma/1.0.1/22.03-lts-sp4/Dockerfile) | gemma 1.0.1 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[1.0.1-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gemma/1.0.1/24.03-lts-sp3/Dockerfile) | gemma 1.0.1 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[1.0.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gemma/1.0.1/24.03-lts-sp4/Dockerfile) | gemma 1.0.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.0.1-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gemma/1.0.1/24.03-lts-sp1/Dockerfile) | gemma 1.0.1 on openEuler 24.03-LTS-SP1 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/gemma` image from docker

	```bash
	docker pull openeuler/gemma:{Tag}
	```

- Display the GEMMA command line help

	```bash
	docker run --rm openeuler/gemma:{Tag} gemma -h
	```

- Compute a kinship matrix in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/gemma:{Tag} \
	    gemma -g ./example/mouse_hs1940.geno.txt.gz -p ./example/mouse_hs1940.pheno.txt -gk -o mouse_hs1940
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-gemma openeuler/gemma:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-gemma
	```

- To get an interactive shell

	```bash
	docker exec -it my-gemma bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
