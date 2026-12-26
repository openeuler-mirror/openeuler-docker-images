# Quick reference

- The official nanopack docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# nanopack | openEuler

Current nanopack docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Overview of my long read processing and analysis tools.

The following Python tools are installed:

- **NanoPlot**: creating many relevant plots derived from reads (fastq), alignments (bam) and albacore summary files.
- **NanoComp**: comparing multiple runs on read length and quality based on reads (fastq), alignments (bam) or albacore summary files.
- **NanoQC**: Generating plots to investigate nucleotide composition and quality distribution at the end of reads.
- **NanoStat**: Create a statistical summary from reads, an alignment or a summary file.
- **NanoFilt**: Streaming script for filtering a fastq file based on a minimum length, minimum quality cut-off, minimum and maximum average GC. Also trimming nucleotides from either read ends is an option.
- **NanoLyse**: Streaming script for filtering a fastq file to remove reads mapping to the lambda phage genome (control DNA used in nanopore sequencing). Uses minimap2/mappy.

The python scripts are written and tested for Python >= 3.6. With `pip install nanopack` all python tools can be installed simultaneously, but using a conda environment is encouraged.

Learn more on [GitHub - wdecoster/nanopack: An overview of all nanopack tools](https://github.com/wdecoster/nanopack).

# Supported tags and respective Dockerfile links

The tag of each `nanopack` docker image is consist of the version of `nanopack` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[4059a0a-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/nanopack/4059a0a/24.03-lts-sp4/Dockerfile) | nanopack 4059a0a on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/nanopack` image from docker

	```bash
	docker pull openeuler/nanopack:{Tag}
	```

- Display the installed NanoPlot version

	```bash
	docker run --rm openeuler/nanopack:{Tag} NanoPlot --version
	```

- Generate statistics from a fastq file in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/nanopack:{Tag} \
	    NanoStat --fastq reads.fastq.gz --outdir statreports
	```

- Filter and trim reads with NanoFilt

	```bash
	gunzip -c reads.fastq.gz | docker run --rm -i openeuler/nanopack:{Tag} \
	    NanoFilt -q 10 -l 500 --headcrop 50 | gzip > filtered-reads.fastq.gz
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-nanopack openeuler/nanopack:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-nanopack
	```

- To get an interactive shell

	```bash
	docker exec -it my-nanopack bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
