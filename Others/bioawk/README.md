# Quick reference

- The official bioawk docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# bioawk | openEuler

Current bioawk docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Bioawk is an extension to Brian Kernighan's awk, adding the support of several common biological data formats, including optionally gzip'ed BED, GFF, SAM, VCF, FASTA/Q and TAB-delimited formats with column names. It also adds a few built-in functions and an command line option to use TAB as the input/output delimiter. When the new functionality is not used, bioawk is intended to behave exactly the same as the original BWK awk.

Learn more on [GitHub - lh3/bioawk: BWK awk modified for biological data](https://github.com/lh3/bioawk).

# Supported tags and respective Dockerfile links

The tag of each `bioawk` docker image is consist of the version of `bioawk` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/bioawk/1.0/24.03-lts-sp4/Dockerfile) | bioawk 1.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/bioawk` image from docker

	```bash
	docker pull openeuler/bioawk:{Tag}
	```

- List the supported formats

	```bash
	docker run --rm openeuler/bioawk:{Tag} bioawk -c help
	```

- Reverse complement FASTA

	```bash
	printf '>s1\nACGT\n' | docker run --rm -i openeuler/bioawk:{Tag} \
	    bioawk -c fastx '{print ">"$name;print revcomp($seq)}'
	```

- Extract mapped reads with header from a SAM file

	Place `aln.sam` in the current directory and run:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/bioawk:{Tag} \
	    bioawk -Hc sam '!and($flag,4)' aln.sam
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-bioawk openeuler/bioawk:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-bioawk
	```

- To get an interactive shell

	```bash
	docker exec -it my-bioawk bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
