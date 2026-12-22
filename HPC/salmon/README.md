# Quick reference
- The official salmon docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# salmon | openEuler
salmon is a **wicked**-fast program for highly-accurate, transcript-level quantification from RNA-seq data. It pairs a fast mapping stage — *selective alignment*, or alignment-free *sketch* mode (`--sketch`) — with a massively-parallel statistical model (EM/VBEM over equivalence classes) to estimate transcript abundances. You can give salmon raw sequencing reads, or regular alignments to the transcriptome (an **unsorted** BAM), and it uses the same inference engine either way.

salmon 2.0 ships as a single portable binary: no compiler, Boost, or system libraries to install.

Learn more on [salmon | salmon](https://combine-lab.github.io/salmon/).

# Supported tags and respective Dockerfile links
The tag of each salmon docker image is consist of the version of salmon and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.13.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/salmon/2.13.0/24.03-lts-sp4/Dockerfile) | salmon 2.13.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[2.14.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/salmon/2.14.0/24.03-lts-sp4/Dockerfile) | salmon 2.14.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the salmon docker image from DockerHub:
	```bash
	docker pull openeuler/salmon:{Tag}
	```
- Run the Docker container to launch the salmon environment:
	```bash
	docker run -it openeuler/salmon:{Tag}
	```
- Verify the installation inside the container:
	```bash
	docker run --rm openeuler/salmon:{Tag} --version
	```
- Build a reusable index from a transcriptome and quantify reads:
	```bash
	docker run --rm -v /path/to/data:/data -w /data openeuler/salmon:{Tag} index -t transcripts.fasta -i salmon_index -p 16
	docker run --rm -v /path/to/data:/data -w /data openeuler/salmon:{Tag} quant -i salmon_index -l A -1 reads_1.fastq -2 reads_2.fastq -p 4 -o sample_quant
	```
- Start a container that stays running for log inspection and command execution:
	```bash
	docker run -dit --name my-salmon --entrypoint /bin/bash openeuler/salmon:{Tag} -c 'exec sleep infinity'
	```
- Check the logs of the running container:
	```bash
	docker logs -f my-salmon
	```
- Execute a salmon command in the running container:
	```bash
	docker exec -it my-salmon salmon --version
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
