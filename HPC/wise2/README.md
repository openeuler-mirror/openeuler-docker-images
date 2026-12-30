# Quick reference

- The official Wise2 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Wise2 | openEuler

The Wise2 package is now a rather stately bioinformatics package that has be around for a while. Its key programs are genewise, a program for aligning proteins or protein HMMs to DNA, and dynamite a rather cranky "macro language" which automates the production of dynamic programming.

Learn more on [Wise2](https://www.ebi.ac.uk/~birney/wise2).

# Supported tags and respective Dockerfile links

The tag of each `wise2` docker image is consist of the version of `wise2` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[2.4.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/wise2/2.4.1/24.03-lts-sp4/Dockerfile)| Wise2 2.4.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/wise2` image from DockerHub

	```bash
	docker pull openeuler/wise2:{Tag}
	```

- Run the `genewise` command to check the Wise2 version

	```bash
	docker run --rm openeuler/wise2:{Tag} genewise -version
	```

- Run a protein-to-genome alignment against mounted data

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/wise2:{Tag} genewise protein.pep genomic.dna
	```

- View the logs of a running container

	```bash
	docker logs <container>
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it <container> bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
