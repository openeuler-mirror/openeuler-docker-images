# Quick reference

- The official seqwish docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# seqwish | openEuler
Current seqwish docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

seqwish implements a lossless conversion from pairwise alignments between sequences to a variation graph encoding the sequences and their alignments.

Learn more on [GitHub - pangenome/seqwish: alignment to variation graph inducer](https://github.com/pangenome/seqwish).

# Supported tags and respective Dockerfile links
The tag of each `seqwish` docker image is consist of the version of `seqwish` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[0.7.12-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/seqwish/0.7.12/24.03-lts-sp4/Dockerfile)| seqwish 0.7.12 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/seqwish` image from docker

	```bash
	docker pull openeuler/seqwish:{Tag}
	```

- Start a container to check the seqwish version

	```bash
	docker run --rm openeuler/seqwish:{Tag} seqwish --version
	```

- Induce a variation graph from sequences and alignments in a mounted working directory

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/seqwish:{Tag} seqwish -s sequences.fa -p alignments.paf -g output.gfa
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
