# Quick reference
- The official wtdbg2 docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# wtdbg | openEuler
Wtdbg2 is a *de novo* sequence assembler for long noisy reads produced by PacBio or Oxford Nanopore Technologies (ONT). It assembles raw reads without error correction and then builds the consensus from intermediate assembly output. Wtdbg2 is able to assemble the human and even the 32Gb Axolotl genome at a speed tens of times faster than CANU and FALCON while producing contigs of comparable base accuracy.

Learn more on [wtdbg2](https://github.com/ruanjue/wtdbg2).

# Supported tags and respective Dockerfile links
The tag of each wtdbg docker image is consist of the version of wtdbg and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/wtdbg/2.5/24.03-lts-sp4/Dockerfile) | wtdbg 2.5 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the wtdbg docker image from DockerHub:
	```bash
	docker pull openeuler/wtdbg:{Tag}
	```
- Run the Docker container to launch the wtdbg environment:
	```bash
	docker run -it --name my-wtdbg openeuler/wtdbg:{Tag}
	```
- Assemble raw reads inside the container:
	```bash
	docker run --rm -v /path/to/data:/data openeuler/wtdbg:{Tag} wtdbg2 -x rs -g 4.6m -t 16 -i /data/reads.fa.gz -fo /data/dbg
	```
- Verify the installation inside the container:
	```bash
	wtdbg2 -V
	```
- Check the logs of the running container:
	```bash
	docker logs -f my-wtdbg
	```
- Execute a wtdbg2 command in the running container:
	```bash
	docker exec -it my-wtdbg wtdbg2 -V
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
