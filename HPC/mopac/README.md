# Quick reference

- The official MOPAC docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# MOPAC | openEuler
MOPAC is a popular semiempirical quantum chemistry package that was first released in 1983. MOPAC can perform quantum mechanical calculations of molecules and materials, much like *ab initio* quantum chemistry packages such as [Gaussian](https://www.gaussian.com). Semiempirical calculations are around 1000x faster than *ab initio* calculations, but they are usually less accurate and less predictive because they rely on simplified models fit to experimental data rather than more complicated and comprehensive theories. The speed and ease-of-use of MOPAC make it a good teaching tool, either to teach physical chemistry concepts to students or to prepare for the use of more expensive quantum chemistry software. It can also be useful for high-throughput calculations in screening and informatics applications.

Learn more on [MOPAC](https://openmopac.net/).

# Supported tags and respective Dockerfile links
The tag of each `mopac` docker image is consist of the version of `mopac` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[23.2.6-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/mopac/23.2.6/24.03-lts-sp4/Dockerfile)| MOPAC 23.2.6 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[23.3.0-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/mopac/23.3.0/24.03-lts-sp3/Dockerfile)| MOPAC 23.3.0 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[23.3.0-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/mopac/23.3.0/22.03-lts-sp4/Dockerfile)| MOPAC 23.3.0 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[23.3.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/mopac/23.3.0/24.03-lts-sp4/Dockerfile)| MOPAC 23.3.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[23.3.0-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/mopac/23.3.0/24.03-lts-sp1/Dockerfile)| MOPAC 23.3.0 on openEuler 24.03-LTS-SP1 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/mopac` image from docker

	```bash
	docker pull openeuler/mopac:{Tag}
	```

- Start a container to check the MOPAC version

	```bash
	docker run --rm openeuler/mopac:{Tag} mopac --version
	```

- Run a MOPAC calculation

	MOPAC reads its input from a `.mop` input file. Mount the working directory containing the input file and run the calculation:

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/mopac:{Tag} mopac example_scf.mop
	```

- Start an interactive container

	```bash
	docker run -it --name my-mopac openeuler/mopac:{Tag}
	```

- View the logs of a running container

	```bash
	docker logs my-mopac
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it my-mopac bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
