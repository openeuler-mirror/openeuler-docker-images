# Quick reference

- The official GRIDSS docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# GRIDSS | openEuler

GRIDSS is a module software suite containing tools useful for the detection of genomic rearrangements. GRIDSS includes a genome-wide break-end assembler, as well as a structural variation caller for Illumina sequencing data. GRIDSS calls variants based on alignment-guided positional de Bruijn graph genome-wide break-end assembly, split read, and read pair evidence.

Learn more on [GRIDSS](https://github.com/PapenfussLab/gridss).

# Supported tags and respective Dockerfile links

The tag of each `gridss` docker image is consist of the version of `gridss` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
| [2.13.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/gridss/2.13.2/24.03-lts-sp4/Dockerfile) | GRIDSS 2.13.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

Here, users can select the corresponding `{Tag}` by requirements.

- Pull the `openeuler/gridss` image from docker

	```bash
	docker pull openeuler/gridss:{Tag}
	```

- Start an interactive GRIDSS container

	```bash
	docker run -it --name my-gridss openeuler/gridss:{Tag}
	```

- Check the logs of the running container

	```bash
	docker logs -f my-gridss
	```

- Execute a GRIDSS command in the running container

	```bash
	docker exec -it my-gridss gridss
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
