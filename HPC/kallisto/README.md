# Quick reference

- The official kallisto docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# kallisto | openEuler
__kallisto__ is a program for quantifying abundances of transcripts from
RNA-Seq data, or more generally of target sequences using high-throughput
sequencing reads. It is based on the novel idea of _pseudoalignment_ for
rapidly determining the compatibility of reads with targets, without the need
for alignment. On benchmarks with standard RNA-Seq data, __kallisto__ can
quantify 30 million human bulk RNA-seq reads in less than 3  minutes on a Mac desktop
computer using only the read sequences and a transcriptome index that
itself takes than 10 minutes to build. Pseudoalignment of reads
preserves the key information needed for quantification, and __kallisto__
is therefore not only fast, but also comparably accurate to other existing
quantification tools. In fact, because the pseudoalignment procedure is
robust to errors in the reads, in many benchmarks __kallisto__
significantly outperforms existing tools.

Learn more on [kallisto | bustools](https://kallisto.readthedocs.io/en/latest/).

# Supported tags and respective Dockerfile links
The tag of each kallisto docker image is consist of the version of kallisto and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[0.52.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/kallisto/0.52.0/24.03-lts-sp4/Dockerfile) | kallisto 0.52.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the kallisto docker image from DockerHub:
	```bash
	docker pull openeuler/kallisto:{Tag}
	```
- Run the Docker container to launch the kallisto environment:
	```bash
	docker run -it openeuler/kallisto:{Tag}
	```
- Verify the installation inside the container:
	```bash
	docker run --rm openeuler/kallisto:{Tag} kallisto version
	```
- Build an index from a transcriptome FASTA file:
	```bash
	docker run --rm -v /path/to/data:/data -w /data openeuler/kallisto:{Tag} kallisto index -i index.idx transcripts.fasta
	```
- Quantify paired-end reads against the index:
	```bash
	docker run --rm -v /path/to/data:/data -w /data openeuler/kallisto:{Tag} kallisto quant -i index.idx -o output_dir R1.fastq.gz R2.fastq.gz
	```
- Start a container that stays running for log inspection and command execution:
	```bash
	docker run -dit --name my-kallisto openeuler/kallisto:{Tag}
	```
- Check the logs of the running container:
	```bash
	docker logs -f my-kallisto
	```
- Execute a kallisto command in the running container:
	```bash
	docker exec -it my-kallisto kallisto version
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
