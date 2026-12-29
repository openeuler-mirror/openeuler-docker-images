# Quick reference

- The official allhic docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# allhic | openEuler
Current allhic docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

ALLHiC can be used to scaffold genomic contigs based on Hi-C data, which is particularly effectively for auto-polyploid or heterozygous diploid genomes.

ALLHiC provides the following subcommands:
- `extract`: Extract does a fair amount of preprocessing: 1) extract inter-contig links into a more compact form, specifically into `.clm`; 2) extract intra-contig links and build a distribution; 3) count up the restriction sites to be used in normalization (similar to LACHESIS); 4) bundles the inter-contig links into pairs of contigs.
- `prune`: Prune pairs file to remove allelic/cross-allelic links.
- `partition`: Given a target `k`, number of partitions, the goal of the partitioning is to separate all the contigs into separate clusters.
- `optimize`: Given a set of Hi-C contacts between contigs, as specified in the clmfile, reconstruct the highest scoring ordering and orientations for these contigs.
- `build`: Build genome release, including `.agp` and `.fasta` output.
- `plot`: Use `d3.js` to visualize the heatmap.

Learn more on [GitHub - tanghaibao/allhic: Genome scaffolding based on HiC data in heterozygous and high ploidy genomes](https://github.com/tanghaibao/allhic).

# Supported tags and respective Dockerfile links
The tag of each `allhic` docker image is consist of the version of `allhic` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [0.9.14-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/allhic/0.9.14/24.03-lts-sp4/Dockerfile) | allhic 0.9.14 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/allhic` image from docker

	```bash
	docker pull openeuler/allhic:{Tag}
	```

- Display the ALLHiC help information

	```bash
	docker run --rm openeuler/allhic:{Tag} --help
	```

- Show the installed ALLHiC version

	```bash
	docker run --rm openeuler/allhic:{Tag} --version
	```

- Run the upstream simulation optimize example with the bundled test data

	```bash
	docker run --rm openeuler/allhic:{Tag} optimize /opt/allhic/tests/simulation/test.ids /opt/allhic/tests/simulation/test.clm --skipGA
	```

- Run ALLHiC on data mounted from the host

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/allhic:{Tag} extract input.bam genome.fasta
	```

- Start a long-running container for exploration

	```bash
	docker run -dit --name my-allhic --entrypoint /bin/bash openeuler/allhic:{Tag} -c 'exec sleep infinity'
	```

- View the container logs

	```bash
	docker logs -f my-allhic
	```

- To get an interactive shell

	```bash
	docker exec -it my-allhic bash
	```

- Execute an ALLHiC command in the running container

	```bash
	docker exec -it my-allhic allhic --version
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
