# Quick reference
- The official RepeatMasker docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# RepeatMasker | openEuler
RepeatMasker is a program that screens DNA sequences for interspersed repeats and low complexity DNA sequences. The output of the program is a detailed annotation of the repeats that are present in the query sequence as well as a modified version of the query sequence in which all the annotated repeats have been masked (default: replaced by Ns). Sequence comparisons in RepeatMasker are performed by one of several available alignment programs:

- RMBlast, a variant of NCBI blastn that supports substitution matrices, complexity adjusted scoring and masklevel filtering.
- crossmatch, an efficient implementation of the Smith-Waterman-Gotoh algorithm developed by Phil Green.
- NHMMER, a profile Hidden Markov Model aligner written by Travis Wheeler and Sean Eddy.
- ABBLAST, A blast variant developed by Warren Gish.

Learn more on [RepeatMasker Home Page](https://www.repeatmasker.org/).

# Supported tags and respective Dockerfile links
The tag of each RepeatMasker docker image is consist of the version of RepeatMasker and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[4.2.4-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/repeatmasker/4.2.4/24.03-lts-sp4/Dockerfile) | RepeatMasker 4.2.4 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the RepeatMasker docker image from DockerHub:
	```bash
	docker pull openeuler/repeatmasker:{Tag}
	```
- Run the Docker container to launch the RepeatMasker environment:
	```bash
	docker run -it --name my-repeatmasker openeuler/repeatmasker:{Tag}
	```
- View the logs of a running container:
	```bash
	docker logs my-repeatmasker
	```
- Open an interactive shell inside a running container:
	```bash
	docker exec -it my-repeatmasker bash
	```
- Verify the installation inside the container:
	```bash
	RepeatMasker -v
	```
- Mask repeats in a query sequence using a custom repeat library:
	```bash
	RepeatMasker -lib mylib.fa query.fa
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
