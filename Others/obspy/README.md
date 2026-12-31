# Quick reference

- The official ObsPy docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# ObsPy | openEuler

Current ObsPy docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

ObsPy is an open-source project dedicated to provide a **Python framework for processing seismological** data. It provides parsers for common file formats, clients to access data centers and seismological signal processing routines which allow the manipulation of seismological time series.

ObsPy is licensed under the GNU Lesser General Public License (LGPL) v3.0.

Learn more on [ObsPy Documentation (1.5.2) — ObsPy 1.5.2 documentation](https://docs.obspy.org/).

# Supported tags and respective Dockerfile links

The tag of each `obspy` docker image is consist of the version of `obspy` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.5.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/obspy/1.5.2/24.03-lts-sp4/Dockerfile) | ObsPy 1.5.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/obspy` image from docker

	```bash
	docker pull openeuler/obspy:{Tag}
	```

- Display the ObsPy version

	```bash
	docker run --rm openeuler/obspy:{Tag} python3 -c "import obspy; print(obspy.__version__)"
	```

- Run a basic ObsPy script

	```bash
	docker run --rm openeuler/obspy:{Tag} python3 -c "from obspy import read; st = read(); st.filter(type='highpass', freq=3.0); st = st.select(component='Z'); print(st)"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-obspy openeuler/obspy:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-obspy
	```

- To get an interactive shell

	```bash
	docker exec -it my-obspy bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
