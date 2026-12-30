# Quick reference
- The official lastz docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# lastz | openEuler
LASTZ is a drop-in replacement for BLASTZ, and is backward compatible with BLASTZ's command-line syntax. LASTZ is a tool for (1) aligning two DNA sequences, and (2) inferring appropriate scoring parameters automatically. The two executables are basically the same program; the only difference is that `lastz` uses integer scores, while `lastz_D` uses floating-point scores.

Learn more on [LASTZ](https://lastz.github.io/lastz/).

# Supported tags and respective Dockerfile links
The tag of each lastz docker image is consist of the version of lastz and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[1.04.60-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/lastz/1.04.60/24.03-lts-sp4/Dockerfile) | lastz 1.04.60 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/lastz` image from docker

	```bash
	docker pull openeuler/lastz:{Tag}
	```

- Start a container to launch the lastz environment

	```bash
	docker run -it --name my-lastz openeuler/lastz:{Tag}
	```

- Verify the installation inside the container

	```bash
	lastz --version
	```

- Align two DNA sequences

	```bash
	lastz target.fa query.fa --format=maf > alignment.maf
	```

- View the logs of a running container

	```bash
	docker logs <container>
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it my-lastz /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
