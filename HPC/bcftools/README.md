# Quick reference

- The official BCFtools docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# BCFtools | openEuler

This is the official development repository for BCFtools. It contains all the vcf* commands which previously lived in the htslib repository (such as vcfcheck, vcfmerge, vcfisec, etc.) and the samtools BCF calling from bcftools subdirectory of samtools.

Learn more on [Bcftools by samtools](http://samtools.github.io/bcftools/).

# Supported tags and respective Dockerfile links

The tag of each `bcftools` docker image is consist of the version of `bcftools` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
| [1.25-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/bcftools/1.25/24.03-lts-sp4/Dockerfile) | BCFtools 1.25 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

Here, users can select the corresponding `{Tag}` by requirements.

- Pull the `openeuler/bcftools` image from docker

	```bash
	docker pull openeuler/bcftools:{Tag}
	```

- Start an interactive bcftools instance

	```bash
	docker run -it --name my-bcftools openeuler/bcftools:{Tag}
	```

- Check the logs of the running container

	```bash
	docker logs -f my-bcftools
	```

- Execute a BCFtools command in the running container

	```bash
	docker exec -it my-bcftools bcftools --version
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
