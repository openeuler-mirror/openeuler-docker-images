# Quick reference

- The official deal.II C++ finite element library docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# deal.ii | openEuler
Current deal.II docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

deal.II is a C++ program library targeted at the computational solution of partial differential equations using adaptive finite elements. It uses state-of-the-art programming techniques to offer you a modern interface to the complex data structures and algorithms required.

Learn more on [deal.II - The deal.II Finite Element Library](https://dealii.org/).

# Supported tags and respective Dockerfile links
The tag of each `deal.ii` docker image is consist of the version of `deal.II` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[9.8.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/deal.ii/9.8.0/24.03-lts-sp4/Dockerfile) | deal.II 9.8.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/deal.ii` image from docker

	```bash
	docker pull openeuler/deal.ii:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/deal.ii:{Tag} bash
	```

- Build and run the official step-1 example inside the container

	```bash
	docker run -it --rm openeuler/deal.ii:{Tag} bash -c "cp -r /usr/local/examples/step-1 /tmp/step-1 && cmake -S /tmp/step-1 -B /tmp/build && cmake --build /tmp/build -j\$(nproc) && /tmp/build/step-1"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-dealii openeuler/deal.ii:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-dealii
	```

- Open an interactive shell in a running container

	```bash
	docker exec -it my-dealii /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
