# Quick reference

- The official py4vasp container image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# py4vasp | openEuler
Current py4vasp docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

py4vasp is a Python interface to extract data from VASP calculations. It is intended mainly to get a quick look at the data and provide the functionality to export it into common formats that can be used by other more sophisticated postprocessing tools. The second domain of application is for people that want to write Python scripts based on the data calculated by VASP. This tool interfaces directly with the new HDF5 file format and thereby avoids parsing issues associated with the XML or OUTCAR files.

Learn more on [py4vasp](https://vasp.at/py4vasp/latest/).

# Supported tags and respective Dockerfile links
The tag of each py4vasp container image is consist of the version of py4vasp and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[1.0.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/py4vasp/1.0.0/24.03-lts-sp4/Dockerfile)| py4vasp 1.0.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Pull the `openeuler/py4vasp` image from `hub.docker.com`
	```
	docker pull openeuler/py4vasp:{Tag}
	```
- Start a `py4vasp` container
	```
	docker run -it --name my-py4vasp openeuler/py4vasp:{Tag}
	```
- Verify the py4vasp installation
	```
	docker run --rm openeuler/py4vasp:{Tag} py4vasp --help
	```
- Check the installed py4vasp version
	```
	docker run --rm openeuler/py4vasp:{Tag} python3 -c "import py4vasp; print(py4vasp.__version__)"
	```
- View the container logs
	```
	docker logs my-py4vasp
	```
- Open a shell inside the running container
	```
	docker exec -it my-py4vasp bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
