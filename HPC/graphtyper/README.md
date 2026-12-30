# Quick reference

- The official graphtyper docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Graphtyper | openEuler
graphtyper is a graph-based variant caller capable of genotyping population-scale short read data sets. It represents a reference genome and known variants of a genomic region using an acyclic graph structure (a "pangenome reference"), which high-throughput sequence reads are re-aligned to for the purpose of discovering and genotyping SNPs, small indels, and structural variants.

Learn more on [GraphTyper](https://github.com/DecodeGenetics/graphtyper).

# Supported tags and respective Dockerfile links
The tag of each graphtyper docker image is consist of the version of graphtyper and the version of basic image. The details are as follows
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.7.7-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/graphtyper/2.7.7/24.03-lts-sp4/Dockerfile) | graphtyper 2.7.7 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the graphtyper docker image from DockerHub:
	```docker pull openeuler/graphtyper:{Tag}```
- Run the Docker container to launch the graphtyper environment.
	```docker run -it --name my-graphtyper openeuler/graphtyper:{Tag}```
- View the logs of a running container:
	```docker logs my-graphtyper```
- Open an interactive shell inside a running container:
	```docker exec -it my-graphtyper bash```
- Verify the installation inside the container:
	```graphtyper --help```
- Genotype small variants with the genotype subcommand:
	```graphtyper genotype <REFERENCE.fa> --sams=<BAMLIST_OR_CRAMLIST> --region=<chrA:begin-end> --threads=<T>```
- Genotype structural variants with the genotype_sv subcommand:
	```graphtyper genotype_sv <REFERENCE.fa> <input.vcf.gz> --sams=<BAMLIST_OR_CRAMLIST> --region=<chrA:begin-end> --threads=<T>```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
