# Quick reference

- The official bismark docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# bismark | openEuler
Current bismark docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Bismark is now the Rust suite, generally available. The bisulfite aligner and methylation tools have been rewritten from Perl to Rust: byte-identical to Perl v0.25.1 on the faithful default path (apart from the version string), faster, and lower-memory — and this is the supported default.

Bismark is a program to map bisulfite treated sequencing reads to a genome of interest and perform methylation calls in a single step. The output can be easily imported into a genome viewer, such as SeqMonk, and enables a researcher to analyse the methylation levels of their samples straight away. Its main features are:

- Bisulfite mapping and methylation calling in one single step
- Supports single-end and paired-end read alignments
- Supports ungapped, gapped or spliced alignments
- Alignment seed length, number of mismatches etc. are adjustable
- Output discriminates between cytosine methylation in `CpG`, `CHG` and `CHH` context

Learn more on [Bismark | Bismark](https://felixkrueger.github.io/Bismark/).

# Supported tags and respective Dockerfile links
The tag of each bismark docker image is consist of the version of bismark and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[3.6.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/bismark/3.6.0/24.03-lts-sp4/Dockerfile) | Bismark 3.6.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Pull the `openeuler/bismark` image from DockerHub
	```
	docker pull openeuler/bismark:{Tag}
	```
- Check the version and run the container
	```
	docker run --rm openeuler/bismark:{Tag} bismark --version
	```
- Prepare a genome
	```
	docker run --rm -v $(pwd):/data -w /data openeuler/bismark:{Tag} bismark prepare --verbose /data/genome
	```
- Run an alignment
	```
	docker run --rm -v $(pwd):/data -w /data openeuler/bismark:{Tag} bismark --genome /data/genome test_dataset.fastq
	```
- Start a container that stays running for log inspection and command execution
	```
	docker run -dit --name my-bismark --entrypoint /bin/bash openeuler/bismark:{Tag} -c 'exec sleep infinity'
	```
- Check the logs of the running container
	```
	docker logs -f my-bismark
	```
- Execute a command in the running container
	```
	docker exec -it my-bismark bismark --version
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
