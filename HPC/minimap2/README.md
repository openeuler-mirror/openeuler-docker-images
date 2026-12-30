# Quick reference
- The official minimap2 docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# minimap2 | openEuler
Minimap2 is a versatile sequence alignment program that aligns DNA or mRNA sequences against a large reference database. Typical use cases include: (1) mapping PacBio or Oxford Nanopore genomic reads to the human genome; (2) finding overlaps between long reads with error rate up to ~15%; (3) splice-aware alignment of PacBio Iso-Seq or Nanopore cDNA or Direct RNA reads against a reference genome; (4) aligning Illumina single- or paired-end reads; (5) assembly-to-assembly alignment; (6) full-genome alignment between two closely related species with divergence below ~15%.

Learn more on [minimap2](https://github.com/lh3/minimap2).

# Supported tags and respective Dockerfile links
The tag of each minimap2 docker image is consist of the version of minimap2 and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.31-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/minimap2/2.31/24.03-lts-sp4/Dockerfile) | minimap2 2.31 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the minimap2 docker image from DockerHub:
	```bash
	docker pull openeuler/minimap2:{Tag}
	```
- Run the Docker container to launch the minimap2 environment:
	```bash
	docker run -it --name my-minimap2 openeuler/minimap2:{Tag}
	```
- Align reads against a reference genome inside the container:
	```bash
	docker run --rm -v /path/to/data:/data openeuler/minimap2:{Tag} minimap2 -ax map-ont /data/ref.fa /data/reads.fq > /data/aln.sam
	```
- Verify the installation inside the container:
	```bash
	minimap2 --version
	```
- Check the logs of the running container:
	```bash
	docker logs -f my-minimap2
	```
- Execute a minimap2 command in the running container:
	```bash
	docker exec -it my-minimap2 minimap2 --version
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
