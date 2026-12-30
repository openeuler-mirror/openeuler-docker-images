# Quick reference

- The official MACS3 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# MACS3 | openEuler
With the improvement of sequencing techniques, chromatin immunoprecipitation followed by high throughput sequencing (ChIP-Seq) is getting popular to study genome-wide protein-DNA interactions. To address the lack of powerful ChIP-Seq analysis method, we presented the **M**odel-based **A**nalysis of **C**hIP-**S**eq (MACS), for identifying transcript factor binding sites. MACS captures the influence of genome complexity to evaluate the significance of enriched ChIP regions and MACS improves the spatial resolution of binding sites through combining the information of both sequencing tag position and orientation. MACS can be easily used for ChIP-Seq data alone, or with a control sample with the increase of specificity. Moreover, as a general peak-caller, MACS can also be applied to any "DNA enrichment assays" if the question to be asked is simply: *where we can find significant reads coverage than the random background*.

Learn more on [MACS: Model-based Analysis for ChIP-Seq — MACS3 3.1.0 documentation](https://macs3-project.github.io/MACS/).

# Supported tags and respective Dockerfile links
The tag of each MACS3 docker image is consist of the version of MACS3 and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[3.1.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/macs3/3.1.0/24.03-lts-sp4/Dockerfile) | MACS3 3.1.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the MACS3 docker image from DockerHub:
	```bash
	docker pull openeuler/macs3:{Tag}
	```
- Run the Docker container to launch the MACS3 environment:
	```bash
	docker run -it --name my-macs3 openeuler/macs3:{Tag}
	```
- View the logs of a running container:
	```bash
	docker logs my-macs3
	```
- Open an interactive shell inside a running container:
	```bash
	docker exec -it my-macs3 bash
	```
- Verify the installation inside the container:
	```bash
	macs3 --version
	```
- Run peak calling on TF ChIP-seq data:
	```bash
	macs3 callpeak -t ChIP.bam -c Control.bam -f BAM -g hs -n test -B -q 0.01
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
