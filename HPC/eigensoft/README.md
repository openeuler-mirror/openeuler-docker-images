# Quick reference

- The official EIGENSOFT docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# EIGENSOFT | openEuler
The EIGENSOFT package implements methods from the following 2 papers:
Patterson et al. 2006 PLoS Genet 2:e190 (population structure)
Price et al. 2006 Nat Genet 38:904-9 (EIGENSTRAT stratification correction)

Learn more on [GitHub - DReichLab/EIG: Eigen tools by Nick Patterson and Alkes Price lab](https://github.com/DReichLab/EIG).

# Supported tags and respective Dockerfile links
The tag of each `eigensoft` docker image is consist of the version of `eigensoft` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[9.0.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/eigensoft/9.0.0/24.03-lts-sp4/Dockerfile)| EIGENSOFT 9.0.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/eigensoft` image from docker

	```bash
	docker pull openeuler/eigensoft:{Tag}
	```

- Start a container to check the `smartpca` version

	```bash
	docker run --rm openeuler/eigensoft:{Tag} smartpca -v
	```

- Run `smartpca` with a parameter file and mounted working directory

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/eigensoft:{Tag} smartpca -p parfile
	```

- Convert genotype formats with `convertf`

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/eigensoft:{Tag} convertf -p parfile
	```

- Start a container that stays running for log inspection and command execution

	```bash
	docker run -dit --name my-eigensoft --entrypoint /bin/bash openeuler/eigensoft:{Tag} -c 'exec sleep infinity'
	```

- View the logs of a running container

	```bash
	docker logs -f my-eigensoft
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it my-eigensoft /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
