# Quick reference

- The official phylophlan container image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).
# phylophlan | openEuler
Current phylophlan docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

PhyloPhlAn is an integrated pipeline for large-scale phylogenetic profiling of genomes and metagenomes. PhyloPhlAn is an accurate, rapid, and easy-to-use method for large-scale microbial genome characterization and phylogenetic analysis at multiple levels of resolution. PhyloPhlAn can assign both genomes and metagenome-assembled genomes (MAGs) to species-level genome bins (SGBs). PhyloPhlAn can reconstruct strain-level phylogenies using clade-specific maximally informative phylogenetic markers, and can also scale to very-large phylogenies comprising >17,000 microbial species.

Learn more on [phylophlan website](https://huttenhower.sph.harvard.edu/phylophlan).


# Supported tags and respective Dockerfile links
The tag of each phylophlan container image is consist of the version of phylophlan and the version of basic image. The details are as follows

| Tags | Currently |  Architectures|
|------|-----------|---------------|
|[3.2.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/phylophlan/3.2.1/24.03-lts-sp4/Dockerfile)| PhyloPhlAn 3.2.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |


# Usage
- Pull the `openeuler/phylophlan` image from `hub.docker.com`
	```
	docker pull openeuler/phylophlan:{Tag}
	```
- Start a `phylophlan` container
	```
	docker run -itd --name my-phylophlan openeuler/phylophlan:{Tag}
	```
- View the container logs
	```
	docker logs my-phylophlan
	```
- Run a command in the running container
	```
	docker exec -it my-phylophlan phylophlan --version
	```
	Now, you can use PhyloPhlAn according to the [PhyloPhlAn User manual](https://github.com/biobakery/phylophlan/wiki).

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
