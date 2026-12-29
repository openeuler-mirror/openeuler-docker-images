# Quick reference

- The official ensembl-vep docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# ensembl-vep | openEuler

VEP (Variant Effect Predictor) predicts the functional effects of genomic variants. Haplosaurus uses phased genotype data to predict whole-transcript haplotype sequences. Variant Recoder translates between different variant encodings.

Learn more on [Ensembl Variant Effect Predictor (VEP)](https://www.ensembl.org/info/docs/tools/vep/index.html).

# Supported tags and respective Dockerfile links

The tag of each `ensembl-vep` docker image is consist of the version of `ensembl-vep` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[116.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/ensembl-vep/116.3/24.03-lts-sp4/Dockerfile) | ensembl-vep 116.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

Here, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/ensembl-vep` image from docker

	```bash
	docker pull openeuler/ensembl-vep:{Tag}
	```

- Start an interactive ensembl-vep container

	```bash
	docker run -it --name my-vep openeuler/ensembl-vep:{Tag}
	```

- Verify the installation inside the container

	```bash
	docker run --rm openeuler/ensembl-vep:{Tag} vep --help
	```

- Run VEP on input data mounted into the container

	```bash
	docker run --rm -v /path/to/data:/data openeuler/ensembl-vep:{Tag} vep -i /data/input.vcf -o /data/out.txt -offline
	```

- Check the logs of the running container

	```bash
	docker logs -f my-vep
	```

- Execute a command in the running container

	```bash
	docker exec -it my-vep vep --help
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
