# Quick reference

- The official Sniffles docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Sniffles | openEuler

A fast structural variant caller for long-read sequencing, Sniffles2 accurately detect SVs on germline, somatic and population-level for PacBio and Oxford Nanopore read data.

Learn more on [GitHub - fritzsedlazeck/Sniffles: Structural variation caller using third generation sequencing](https://github.com/fritzsedlazeck/Sniffles).

# Supported tags and respective Dockerfile links

The tag of each `sniffles` docker image is consist of the version of `sniffles` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
| [2.8.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/sniffles/2.8.1/24.03-lts-sp4/Dockerfile) | Sniffles 2.8.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

Here, users can select the corresponding `{Tag}` by requirements.

- Pull the `openeuler/sniffles` image from DockerHub

	```bash
	docker pull openeuler/sniffles:{Tag}
	```

- Start an interactive Sniffles container

	```bash
	docker run -it --name my-sniffles openeuler/sniffles:{Tag}
	```

- Call SVs from long read alignments

	```bash
	docker run --rm -v /path/to/data:/data openeuler/sniffles:{Tag} sniffles -i /data/mapped_input.bam -v /data/output.vcf
	```

- Check the logs of the running container

	```bash
	docker logs -f my-sniffles
	```

- Execute a Sniffles command in the running container

	```bash
	docker exec -it my-sniffles sniffles --version
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
