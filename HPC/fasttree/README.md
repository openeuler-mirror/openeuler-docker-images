# Quick reference
- The official FastTree docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# FastTree | openEuler
FastTree infers approximately-maximum-likelihood phylogenetic trees from alignments of nucleotide or protein sequences. FastTree can handle alignments with up to a million of sequences in a reasonable amount of time and memory.
Learn more on [FastTree](https://morgannprice.github.io/fasttree/).

# Supported tags and respective Dockerfile links
The tag of each `fasttree` docker image is consist of the version of `fasttree` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[2.2.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/fasttree/2.2.0/24.03-lts-sp4/Dockerfile)| FastTree 2.2.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/fasttree` image from docker

	```bash
	docker pull openeuler/fasttree:{Tag}
	```

- Start an interactive container

	```bash
	docker run -it --name my-fasttree openeuler/fasttree:{Tag}
	```

- Infer a tree for a protein alignment with the JTT+CAT model

	```bash
	FastTree alignment.file > tree_file
	```

- Check the logs of the running container

	```bash
	docker logs -f my-fasttree
	```

- Open an interactive shell inside the running container

	```bash
	docker exec -it my-fasttree bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
