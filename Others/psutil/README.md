# Quick reference

- The official psutil docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# psutil | openEuler
Current psutil docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

psutil (process and system utilities) is a cross-platform library for retrieving information on running processes and system utilization (CPU, memory, disks, network, sensors) in Python. It is useful mainly for system monitoring, profiling and limiting process resources and management of running processes. It implements many functionalities offered by classic UNIX command line tools such as ps, top, iotop, lsof, netstat, ifconfig, free and others.

Learn more on [psutil: Process and System Utilities for Python](https://psutil.readthedocs.io/en/latest/).

# Supported tags and respective Dockerfile links
The tag of each `psutil` docker image is consist of the version of `psutil` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[7.2.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/psutil/7.2.2/24.03-lts-sp4/Dockerfile) | psutil 7.2.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/psutil` image from docker

	```bash
	docker pull openeuler/psutil:{Tag}
	```

- Check the installed psutil version

	```bash
	docker run --rm openeuler/psutil:{Tag} python3 -c "import psutil; print(psutil.__version__)"
	```

- Use psutil in a Python script from the current directory

	Create `example.py`:

	```python
	import psutil

	print(psutil.cpu_count())
	print(psutil.virtual_memory().total)
	for proc in psutil.process_iter(["pid", "name"]):
	    print(proc.info)
	```

	Run it in the container:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/psutil:{Tag} python3 example.py
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-psutil openeuler/psutil:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-psutil
	```

- To get an interactive shell

	```bash
	docker exec -it my-psutil bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
