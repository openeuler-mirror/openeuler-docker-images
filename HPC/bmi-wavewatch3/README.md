# Quick reference
- The official bmi-wavewatch3 docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# bmi-wavewatch3 | openEuler
The *bmi_wavewatch3* Python package provides both a command line interface and a programming interface for downloading and working with WAVEWATCH III data. *bmi_wavewatch3* provides access to the following raster data sources:
- 30 year wave hindcast Phase 1
- 30 year wave hindcast Phase 2
- Production hindcast Singlegrid
- Production hindcast Multigrid

All data sources provide both global and regional grids.
Learn more on [GitHub - csdms/bmi-wavewatch3: Fetch WaveWatch3 data](https://github.com/csdms/bmi-wavewatch3).

# Supported tags and respective Dockerfile links
The tag of each bmi-wavewatch3 docker image is consist of the version of bmi-wavewatch3 and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[0.2.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/bmi-wavewatch3/0.2.0/24.03-lts-sp4/Dockerfile) | bmi-wavewatch3 0.2.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the bmi-wavewatch3 docker image from DockerHub:
	```bash
	docker pull openeuler/bmi-wavewatch3:{Tag}
	```
- Run the Docker container to launch the bmi-wavewatch3 environment:
	```bash
	docker run -it --name my-bmi-wavewatch3 openeuler/bmi-wavewatch3:{Tag}
	```
- Check the logs of the running container:
	```bash
	docker logs my-bmi-wavewatch3
	```
- Open an interactive shell inside the running container:
	```bash
	docker exec -it my-bmi-wavewatch3 bash
	```
- Verify the installation inside the container:
	```bash
	ww3 --help
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
