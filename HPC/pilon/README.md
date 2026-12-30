# Quick reference

- The official Pilon docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# pilon | openEuler
Pilon is an automated genome assembly improvement and variant detection tool. Pilon is a software tool which can be used to automatically improve draft assemblies and to find variation among strains, including large event detection.

Pilon requires as input a FASTA file of the genome along with one or more BAM files of reads aligned to the input FASTA file. Pilon uses read alignment analysis to identify inconsistencies between the input genome and the evidence in the reads, then outputs a FASTA file containing an improved representation of the genome from the read data and an optional VCF file detailing variation seen between the read data and the input genome.

Learn more on [GitHub - broadinstitute/pilon: Pilon is an automated genome assembly improvement and variant detection tool](https://github.com/broadinstitute/pilon).

# Supported tags and respective Dockerfile links

The tag of each `pilon` docker image is consist of the version of `pilon` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
| [1.24-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/pilon/1.24/24.03-lts-sp4/Dockerfile) | Pilon 1.24 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

Here, users can select the corresponding `{Tag}` by requirements.

- Pull the `openeuler/pilon` image from docker

	```bash
	docker pull openeuler/pilon:{Tag}
	```

- Start an interactive Pilon instance

	```bash
	docker run -it --name my-pilon openeuler/pilon:{Tag}
	```

- Verify the installation in the container

	```bash
	docker run --rm openeuler/pilon:{Tag} java -jar /opt/pilon/pilon.jar --version
	```

- Run Pilon with a genome FASTA file and aligned read BAM files

	```bash
	docker run --rm -v /path/to/data:/data openeuler/pilon:{Tag} java -Xmx16G -jar /opt/pilon/pilon.jar --genome /data/genome.fasta --frags /data/frags.bam --output /data/pilon
	```

- Check the logs of the running container

	```bash
	docker logs -f my-pilon
	```

- Execute a Pilon command in the running container

	```bash
	docker exec -it my-pilon pilon --version
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
