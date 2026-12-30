# Quick reference

- The official Delft3D docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# delft3d | openEuler
Current Delft3D docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

This Delft3D repository contains the source code of the simulation engines of the Delft3D 4 and Delft3D Flexible Mesh Suites developed by Deltares. Both modelling suites can be used for the coastal, estuarine, river, rural and urban applications. The Delft3D 4 Suite supports only structured grids. Its successor, the Delft3D FM Suite, allows for unstructured grids including 1D networks. The simulation engines cover hydrodynamics (D-Flow FM, Delft3D-FLOW), hydrology (D-Hydrology), real-time control (D-Real Time Control), morphodynamics (D-Morphology), waves (D-Waves, Delft3D-WAVE), water quality (D-Water Quality, Delft3D-WAQ) and particle tracking (Delft3D-PART).

Learn more on [Delft3D Flexible Mesh Suite | Deltares](https://www.deltares.nl/en/software-and-data/products/delft3d-flexible-mesh-suite).

# Supported tags and respective Dockerfile links
The tag of each `delft3d` docker image is consist of the version of `delft3d` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2027.01-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/delft3d/2027.01/24.03-lts-sp4/Dockerfile) | Delft3D 2027.01 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/delft3d` image from docker

	```bash
	docker pull openeuler/delft3d:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm openeuler/delft3d:{Tag} bash
	```

- Run the D-Flow FM sequential example inside the container

	```bash
	docker run --rm openeuler/delft3d:{Tag} bash -c "cp -r /opt/delft3d/examples/01_dflowfm_sequential /tmp/example && cd /tmp/example && ./run_example.sh"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-delft3d openeuler/delft3d:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-delft3d
	```

- Open an interactive shell in a running container

	```bash
	docker exec -it my-delft3d /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
