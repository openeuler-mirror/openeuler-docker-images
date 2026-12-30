# Quick reference

- The official Picard docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# picard | openEuler
A set of Java command line tools for manipulating high-throughput sequencing (HTS) data and formats.

Picard is implemented using the HTSJDK Java library to support accessing file formats that are commonly used for high-throughput sequencing data such as SAM and VCF.

As of version 3.0, Picard requires Java 1.17.

Learn more on [Picard Tools - By Broad Institute](https://broadinstitute.github.io/picard/).

# Supported tags and respective Dockerfile links

The tag of each `picard` docker image is consist of the version of `picard` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[3.5.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/picard/3.5.0/24.03-lts-sp4/Dockerfile) | Picard 3.5.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

Here, users can select the corresponding `{Tag}` by requirements.

- Pull the `openeuler/picard` image from docker

	```bash
	docker pull openeuler/picard:{Tag}
	```

- Start an interactive picard container

	```bash
	docker run -it --name my-picard openeuler/picard:{Tag}
	```

- Test the Picard installation by listing all available tools

	```bash
	docker run --rm openeuler/picard:{Tag} java -jar /opt/picard/picard.jar -h
	```

- Run a Picard tool in the container, for example view the help of `MarkDuplicates`

	```bash
	docker run --rm -v /path/to/data:/data openeuler/picard:{Tag} java -jar /opt/picard/picard.jar MarkDuplicates --help
	```

- Check the logs of the running container

	```bash
	docker logs -f my-picard
	```

- Execute a command in the running container

	```bash
	docker exec -it my-picard java -jar /opt/picard/picard.jar -h
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
