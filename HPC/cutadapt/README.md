# Quick reference

- The official cutadapt docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).
# cutadapt | openEuler
Current cutadapt docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Cutadapt finds and removes adapter sequences, primers, poly-A tails and other types of unwanted sequence from your high-throughput sequencing reads.

Cleaning your data in this way is often required: Reads from small-RNA sequencing contain the 3’ sequencing adapter because the read is longer than the molecule that is sequenced. Amplicon reads start with a primer sequence. Poly-A tails are useful for pulling out RNA from your sample, but often you don’t want them to be in your reads.

Cutadapt helps with these trimming tasks by finding the adapter or primer sequences in an error-tolerant way. It can also modify and filter single-end and paired-end reads in various ways. Adapter sequences can contain IUPAC wildcard characters. Cutadapt can also demultiplex your reads.

Cutadapt is available under the terms of the MIT license.

Learn more on [Cutadapt — Cutadapt 5.2 documentation](https://cutadapt.readthedocs.io/en/stable/).

# Supported tags and respective Dockerfile links
The tag of each cutadapt docker image is consist of the version of cutadapt and the version of basic image. The details are as follows
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[5.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/cutadapt/5.2/24.03-lts-sp4/Dockerfile) | cutadapt 5.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the cutadapt docker image from DockerHub:
	```docker pull openeuler/cutadapt:{Tag}```
- Run the Docker container to launch the cutadapt environment.
	```docker run -it --name my-cutadapt openeuler/cutadapt:{Tag}```
- View the logs of a running container:
	```docker logs my-cutadapt```
- Open an interactive shell inside a running container:
	```docker exec -it my-cutadapt bash```
- Verify the installation inside the container:
	```cutadapt --version```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
