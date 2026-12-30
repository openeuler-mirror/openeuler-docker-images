# Quick reference
- The official MrBayes docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# MrBayes | openEuler
MrBayes is a program for Bayesian inference and model choice across a wide range of phylogenetic and evolutionary models. MrBayes uses Markov chain Monte Carlo (MCMC) methods to estimate the posterior distribution of model parameters.
Learn more on [MrBayes | index](http://mrbayes.net/).

# Supported tags and respective Dockerfile links
The tag of each MrBayes docker image is consist of the version of MrBayes and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[3.2.10-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/mrbayes/3.2.10/24.03-lts-sp4/Dockerfile) | MrBayes 3.2.10 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the MrBayes docker image from DockerHub:
	```bash
	docker pull openeuler/mrbayes:{Tag}
	```
- Run the Docker container to launch the MrBayes environment:
	```bash
	docker run -it openeuler/mrbayes:{Tag}
	```
- Verify the installation inside the container:
	```bash
	mb -v
	```
- Start a container that stays running for log inspection and command execution:
	```bash
	docker run -dit --name my-mrbayes --entrypoint /bin/bash openeuler/mrbayes:{Tag} -c 'exec sleep infinity'
	```
- Check the logs of the running container:
	```bash
	docker logs -f my-mrbayes
	```
- Execute a command in the running container:
	```bash
	docker exec -it my-mrbayes mb -v
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
