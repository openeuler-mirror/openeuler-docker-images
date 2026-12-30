# Quick reference
- The official PSMC docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# psmc | openEuler
This software package infers population size history from a diploid sequence using the Pairwise Sequentially Markovian Coalescent (PSMC) model.

Learn more on [psmc](https://github.com/lh3/psmc).

# Supported tags and respective Dockerfile links
The tag of each psmc docker image is consist of the version of psmc and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[0.6.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/psmc/0.6.5/24.03-lts-sp4/Dockerfile) | psmc 0.6.5 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the psmc docker image from DockerHub:
	```bash
	docker pull openeuler/psmc:{Tag}
	```
- Run the Docker container to launch the psmc environment:
	```bash
	docker run -it --name my-psmc openeuler/psmc:{Tag}
	```
- Infer population size history inside the container:
	```bash
	docker run --rm -v /path/to/data:/data openeuler/psmc:{Tag} psmc -N25 -t15 -r5 -p "4+25*2+4+6" -o /data/diploid.psmc /data/diploid.psmcfa
	```
- Verify the installation inside the container:
	```bash
	psmc
	```
- Check the logs of the running container:
	```bash
	docker logs -f my-psmc
	```
- Execute a psmc command in the running container:
	```bash
	docker exec -it my-psmc psmc
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
