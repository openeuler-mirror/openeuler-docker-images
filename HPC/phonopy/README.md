# Quick reference

- The official Phonopy docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Phonopy | openEuler
Phonon code mainly written in Python, with the compute-intensive parts handled
by the Rust backend (phonors). Phonopy user documentation is found at
https://phonopy.github.io/phonopy/.

Learn more on [Phonopy](https://phonopy.github.io/phonopy/).

# Supported tags and respective Dockerfile links
The tag of each `phonopy` docker image is consist of the version of `phonopy` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[4.14.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/phonopy/4.14.0/24.03-lts-sp4/Dockerfile)| Phonopy 4.14.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[4.15.0-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/phonopy/4.15.0/24.03-lts-sp3/Dockerfile)| Phonopy 4.15.0 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[4.15.1-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/phonopy/4.15.1/24.03-lts-sp3/Dockerfile)| Phonopy 4.15.1 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[4.16.0-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/phonopy/4.16.0/24.03-lts-sp3/Dockerfile)| Phonopy 4.16.0 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[4.15.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/phonopy/4.15.0/24.03-lts-sp4/Dockerfile)| Phonopy 4.15.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[4.15.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/phonopy/4.15.1/24.03-lts-sp4/Dockerfile)| Phonopy 4.15.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[4.16.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/phonopy/4.16.0/24.03-lts-sp4/Dockerfile)| Phonopy 4.16.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[4.16.0-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/phonopy/4.16.0/24.03-lts-sp1/Dockerfile)| Phonopy 4.16.0 on openEuler 24.03-LTS-SP1 | amd64, arm64 |
|[4.15.0-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/phonopy/4.15.0/22.03-lts-sp4/Dockerfile)| Phonopy 4.15.0 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[4.15.1-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/phonopy/4.15.1/22.03-lts-sp4/Dockerfile)| Phonopy 4.15.1 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[4.16.0-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/phonopy/4.16.0/22.03-lts-sp4/Dockerfile)| Phonopy 4.16.0 on openEuler 22.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/phonopy` image from Docker Hub

	```bash
	docker pull openeuler/phonopy:{Tag}
	```

- Start an interactive container to launch the Phonopy environment

	```bash
	docker run -it openeuler/phonopy:{Tag}
	```

- Verify the installation inside the container

	```bash
	python3 -c "import phonopy; print(phonopy.__version__)"
	```

- Generate displacements from a unit cell in the working directory

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/phonopy:{Tag} phonopy-init -d --dim="2 2 2"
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
