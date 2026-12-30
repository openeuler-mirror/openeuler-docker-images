# Quick reference

- The official BEAST docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# beast | openEuler

BEAST X is a cross-platform program for Bayesian analysis of molecular sequences using MCMC. It is entirely orientated towards rooted, time-measured phylogenies inferred using strict or relaxed molecular clock models. It can be used as a method of reconstructing phylogenies but is also a framework for testing evolutionary hypotheses without conditioning on a single tree topology. BEAST X uses MCMC to average over tree space, so that each tree is weighted proportional to its posterior probability. We include a simple to use user-interface program for setting up standard analyses and a suit of programs for analysing the results.

Learn more on [BEAST Software - Bayesian Evolutionary Analysis Sampling Trees | BEAST Documentation](https://beast.community/).

# Supported tags and respective Dockerfile links

The tag of each `beast` docker image is consist of the version of `beast` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
| [10.6.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/beast/10.6.0/24.03-lts-sp4/Dockerfile) | BEAST X 10.6.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

Here, users can select the corresponding `{Tag}` by requirements.

- Pull the `openeuler/beast` image from docker

	```bash
	docker pull openeuler/beast:{Tag}
	```

- Start an interactive BEAST instance

	```bash
	docker run -it --name my-beast openeuler/beast:{Tag}
	```

- Run a BEAST analysis in the container

	```bash
	docker run --rm -v /path/to/data:/data openeuler/beast:{Tag} beast analysis.xml
	```

- Check the logs of the running container

	```bash
	docker logs -f my-beast
	```

- Execute a BEAST command in the running container

	```bash
	docker exec -it my-beast beast -version
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
