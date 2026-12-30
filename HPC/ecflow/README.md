# Quick reference

- The official ecFlow docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# ecFlow | openEuler
*ecFlow* is a client/server workflow package that enables users to run a large number of programs (with dependencies on each other and on time) in a controlled environment. It provides tolerance for hardware and software failures, combined with restart capabilities. It is used at ECMWF to run all our operational suites across a range of platforms.

Learn more on [Welcome to ecFlow’s documentation — ecflow 5.19.0 documentation](https://ecflow.readthedocs.io/en/5.19.0/).

# Supported tags and respective Dockerfile links
The tag of each `ecflow` docker image is consist of the version of `ecflow` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[5.19.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/ecflow/5.19.0/24.03-lts-sp4/Dockerfile)| ecFlow 5.19.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/ecflow` image from docker

	```bash
	docker pull openeuler/ecflow:{Tag}
	```

- Show the ecFlow server version

	```bash
	docker run --rm openeuler/ecflow:{Tag} ecflow_server --version
	```

- Start an ecFlow server container

	```bash
	docker run -d --name my-ecflow -p 3141:3141 openeuler/ecflow:{Tag}
	```

- Ping the running ecFlow server

	```bash
	docker exec my-ecflow ecflow_client --ping --host=localhost --port=3141
	```

- Check the Python API version

	```bash
	docker run --rm openeuler/ecflow:{Tag} python3 -c "import ecflow; print(ecflow.__version__)"
	```

- Check the logs of the running container

	```bash
	docker logs -f my-ecflow
	```

- Open an interactive shell inside the running container

	```bash
	docker exec -it my-ecflow bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
