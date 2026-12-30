# Quick reference

- The official SAMtools docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# SAMtools | openEuler

This is the official development repository for samtools.

The original samtools package has been split into three separate but tightly coordinated projects:
- [htslib](https://github.com/samtools/htslib): C-library for handling high-throughput sequencing data
- samtools: mpileup and other tools for handling SAM, BAM, CRAM
- [bcftools](https://github.com/samtools/bcftools): calling and other tools for handling VCF, BCF

Learn more on [Samtools](https://www.htslib.org/).

# Supported tags and respective Dockerfile links

The tag of each `samtools` docker image is consist of the version of `samtools` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
| [1.25-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/samtools/1.25/24.03-lts-sp4/Dockerfile) | SAMtools 1.25 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

Here, users can select the corresponding `{Tag}` by requirements.

- Pull the `openeuler/samtools` image from docker

	```bash
	docker pull openeuler/samtools:{Tag}
	```

- Start an interactive samtools instance

	```bash
	docker run -it --name my-samtools openeuler/samtools:{Tag}
	```

- Check the logs of the running container

	```bash
	docker logs -f my-samtools
	```

- Execute a SAMtools command in the running container

	```bash
	docker exec -it my-samtools samtools --version
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
