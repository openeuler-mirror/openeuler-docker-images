# Quick reference

- The official featureCounts docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# featurecounts | openEuler

Current featurecounts docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

RustQC is a suite of fast QC tools for sequencing data, compiled to a single static binary with no runtime dependencies. It includes featureCounts-compatible gene-level read counting with biotype summaries.

Learn more on [Welcome to RustQC | RustQC](https://seqeralabs.github.io/RustQC/).

# Supported tags and respective Dockerfile links

The tag of each `featurecounts` docker image is consist of the version of `featurecounts` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.0.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/featurecounts/1.0.0/24.03-lts-sp4/Dockerfile) | featurecounts 1.0.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/featurecounts` image from docker

	```bash
	docker pull openeuler/featurecounts:{Tag}
	```

- Display the RustQC command line help

	```bash
	docker run --rm openeuler/featurecounts:{Tag} rustqc --help
	```

- Run featureCounts-compatible read counting

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/featurecounts:{Tag} \
	    rustqc rna sample.markdup.bam --gtf genes.gtf --tools featurecounts -p -o results
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-featurecounts openeuler/featurecounts:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-featurecounts
	```

- To get an interactive shell

	```bash
	docker exec -it my-featurecounts bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
