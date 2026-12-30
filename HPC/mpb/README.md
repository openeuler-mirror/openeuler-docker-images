# Quick reference

- The official MPB docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# MPB | openEuler

MPB is a free and open-source software package for computing electromagnetic band structures and modes.

MPB features:

- Free and open-source software under the GNU GPL.
- Complete scriptability via Python or Scheme APIs.
- Portable to any Unix-like system such as Linux, macOS, and FreeBSD.
- Distributed memory parallelism on any system supporting the MPI standard.
- Fully-vectorial 1d, 2d, 3d calculations.
- Direct, frequency-domain eigensolver.
- Targeted eigensolver.
- Support for arbitrary, anisotropic dielectrics including gyrotropic/magneto-optic materials and non-orthogonal unit cells.
- Field output in the HDF5 data format.

Learn more on [MPB Documentation](https://mpb.readthedocs.io/en/latest).

# Supported tags and respective Dockerfile links

The tag of each MPB docker image is consist of the version of MPB and the version of basic image. The details are as follows:

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[1.12.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/mpb/1.12.1/24.03-lts-sp4/Dockerfile) | mpb 1.12.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

Here, users can select the corresponding `{Tag}` by requirements.

- Pull the `openeuler/mpb` image from DockerHub:

	```bash
	docker pull openeuler/mpb:{Tag}
	```

- Start an interactive MPB container:

	```bash
	docker run -it --name my-mpb openeuler/mpb:{Tag}
	```

- Verify the installation inside the container:

	```bash
	docker run --rm openeuler/mpb:{Tag} mpb --version
	```

- Run an MPB control file:

	```bash
	docker run --rm -v /path/to/your/file.ctl:/workspace/file.ctl openeuler/mpb:{Tag} mpb file.ctl
	```

- Check the logs of the running container:

	```bash
	docker logs -f my-mpb
	```

- Execute a command in the running container:

	```bash
	docker exec -it my-mpb mpb --version
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
