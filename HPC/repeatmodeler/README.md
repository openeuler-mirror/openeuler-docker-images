# Quick reference

- The official RepeatModeler container image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# RepeatModeler | openEuler
Current RepeatModeler docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

RepeatModeler is a de novo transposable element (TE) family identification and modeling package. At the heart of RepeatModeler are three de-novo repeat finding programs ( RECON, RepeatScout and LtrHarvest/Ltr_retriever ) which employ complementary computational methods for identifying repeat element boundaries and family relationships from sequence data.

Learn more on [RepeatModeler](https://github.com/Dfam-consortium/RepeatModeler).

# Supported tags and respective Dockerfile links
The tag of each RepeatModeler container image is consist of the version of RepeatModeler and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.0.9-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/repeatmodeler/2.0.9/24.03-lts-sp4/Dockerfile) | RepeatModeler 2.0.9 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/repeatmodeler` image from DockerHub:

	```bash
	docker pull openeuler/repeatmodeler:{Tag}
	```

- Start a container with a working directory mounted:

	```bash
	docker run -dit --name my-repeatmodeler -v $PWD:/workspace -w /workspace openeuler/repeatmodeler:{Tag} sleep infinity
	```

- Build a database from a genome FASTA file:

	```bash
	docker exec my-repeatmodeler BuildDatabase -name elephant elephant.fa
	```

- Run RepeatModeler:

	```bash
	docker exec my-repeatmodeler RepeatModeler -database elephant -threads 20 -LTRStruct
	```

- Verify the installation inside the container:

	```bash
	docker run --rm openeuler/repeatmodeler:{Tag} RepeatModeler -version
	```

- View the logs of a running container:

	```bash
	docker logs my-repeatmodeler
	```

- Open an interactive shell inside a running container:

	```bash
	docker exec -it my-repeatmodeler bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
