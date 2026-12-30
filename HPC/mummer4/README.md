# Quick reference

- The official MUMmer4 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# MUMmer4 | openEuler
MUMmer is a versatile alignment tool for DNA and protein sequences. The current version (release 4.x) can find all 20 base pair maximal exact matches between two bacterial genomes of ~5 million base pairs each in 20 seconds, using 90 MB of memory, on a typical 1.8 GHz Linux desktop computer. MUMmer can also align incomplete genomes; it handles the 100s or 1000s of contigs from a shotgun sequencing project with ease, and will align them to another set of contigs or a genome, using the `nucmer` utility included with the system. The `promer` utility takes this a step further by generating alignments based upon the six-frame translations of both input sequences.

Learn more on [MUMmer](https://mummer4.github.io/).

# Supported tags and respective Dockerfile links
The tag of each `mummer4` docker image is consist of the version of `mummer4` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[4.0.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/mummer4/4.0.1/24.03-lts-sp4/Dockerfile)| MUMmer 4.0.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/mummer4` image from docker

	```bash
	docker pull openeuler/mummer4:{Tag}
	```

- Start a container to check the MUMmer version

	```bash
	docker run --rm openeuler/mummer4:{Tag} nucmer --version
	```

- Run an interactive container to use the MUMmer environment

	```bash
	docker run -it openeuler/mummer4:{Tag}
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
