# Quick reference

- The official Centrifuge docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Centrifuge | openEuler
Centrifuge is a novel microbial classification engine that enables rapid, accurate and sensitive labeling of reads and quantification of species on desktop computers. The system uses a novel indexing scheme based on the Burrows-Wheeler transform (BWT) and the Ferragina-Manzini (FM) index, optimized specifically for the metagenomic classification problem. Centrifuge requires a relatively small index (4.7 GB for all complete bacterial and viral genomes plus the human genome) and classifies sequences at very high speed, allowing it to process the millions of reads from a typical high-throughput DNA sequencing run within a few minutes. Together these advances enable timely and accurate analysis of large metagenomics data sets on conventional desktop computers.

Learn more on [Centrifuge](http://www.ccb.jhu.edu/software/centrifuge/).

# Supported tags and respective Dockerfile links
The tag of each `centrifuge` docker image is consist of the version of `centrifuge` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.0.4.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/centrifuge/1.0.4.2/24.03-lts-sp4/Dockerfile)| Centrifuge 1.0.4.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/centrifuge` image from docker

	```bash
	docker pull openeuler/centrifuge:{Tag}
	```

- Run Centrifuge to check its version

	```bash
	docker run --rm openeuler/centrifuge:{Tag} centrifuge --version
	```

- Start a background container

	```bash
	docker run -dit --name my-centrifuge openeuler/centrifuge:{Tag} sleep infinity
	```

- Check the logs of the running container

	```bash
	docker logs -f my-centrifuge
	```

- Open an interactive shell inside the running container

	```bash
	docker exec -it my-centrifuge /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
