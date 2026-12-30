# Quick reference

- The official AlphaFold docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# AlphaFold | openEuler

This package provides an implementation of the inference pipeline of AlphaFold v2. For simplicity, we refer to this model as AlphaFold throughout the rest of this document.

Learn more on [GitHub - google-deepmind/alphafold: Open source code for AlphaFold 2.](https://github.com/google-deepmind/alphafold).

# Supported tags and respective Dockerfile links

The tag of each `alphafold` docker image is consist of the version of `alphafold` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[2.3.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/alphafold/2.3.2/24.03-lts-sp4/Dockerfile)| AlphaFold 2.3.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/alphafold` image from docker

	```bash
	docker pull openeuler/alphafold:{Tag}
	```

- Show the available AlphaFold options

	```bash
	docker run --rm openeuler/alphafold:{Tag} --help
	```

- Run an AlphaFold prediction

	The genetic databases and model parameters must be prepared in the data directory. Mount the input and output directories and pass the AlphaFold flags directly to the container:

	```bash
	docker run --rm \
		-v /path/to/fasta:/data/fasta \
		-v /path/to/download_dir:/data \
		-v /path/to/output:/output \
		openeuler/alphafold:{Tag} \
		--fasta_paths=/data/fasta/your_protein.fasta \
		--max_template_date=2022-01-01 \
		--data_dir=/data \
		--output_dir=/output
	```

- Start an interactive shell in the container

	```bash
	docker run -it --rm --entrypoint bash openeuler/alphafold:{Tag}
	```

- Inspect the logs of a container

	```bash
	docker logs <container>
	```

- Execute a command inside a running container

	```bash
	docker exec -it <container> bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
