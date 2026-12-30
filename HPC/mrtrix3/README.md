# Quick reference

- The official MRtrix3 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# MRtrix3 | openEuler
MRtrix3 provides a set of tools to perform various types of diffusion MRI analyses, from various forms of tractography through to next-generation group-level analyses. It is designed with consistency, performance, and stability in mind, and is freely available under an open-source license. It is developed and maintained by a team of experts in the field, fostering an active community of users from diverse backgrounds.

Learn more on [MRtrix3](https://www.mrtrix.org/).

# Supported tags and respective Dockerfile links
The tag of each `mrtrix3` docker image is consist of the version of `mrtrix3` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[3.0.8-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/mrtrix3/3.0.8/24.03-lts-sp4/Dockerfile)| MRtrix3 3.0.8 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/mrtrix3` image from docker

	```bash
	docker pull openeuler/mrtrix3:{Tag}
	```

- Start a container to check the MRtrix3 version

	```bash
	docker run --rm openeuler/mrtrix3:{Tag} mrconvert --version
	```

- Run an MRtrix3 command on data in the current directory

	```bash
	docker run --rm -v $PWD:/data -w /data openeuler/mrtrix3:{Tag} mrconvert input.mif output.nii.gz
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
