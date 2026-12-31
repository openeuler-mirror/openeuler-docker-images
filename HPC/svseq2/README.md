# Quick reference
- The official SVseq2 docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# SVseq2 | openEuler
SVseq2 is a newer version of SVseq1. (Actually quite different in terms of the basic utilities. This version doesn't use BWT anymore, but uses focal regions in finding deletions. However, SVseq2 also uses pair-end information, which is similar to SVseq1.) SVseq2 takes BAM file with soft-clip signature as input, is faster then SVseq1 and is calling both deletions and insertions.
Learn more at [SVseq2 download | SourceForge.net](https://sourceforge.net/projects/svseq2/).

# Supported tags and respective Dockerfile links
The tag of each SVseq2 docker image is consist of the version of SVseq2 and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/svseq2/2/24.03-lts-sp4/Dockerfile) | SVseq2 2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/svseq2` image from DockerHub:

	```bash
	docker pull openeuler/svseq2:{Tag}
	```

- Start a container to enter the SVseq2 environment:

	```bash
	docker run -it openeuler/svseq2:{Tag}
	```

- Call deletions with a reference and a BAM file:

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/svseq2:{Tag} SVseq2 -r reference.fa -b bam_file_list -c chr --o result.txt
	```

- Call insertions:

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/svseq2:{Tag} SVseq2 -insertion -b bam_file_list -c chr --o result.txt
	```

- View the logs of a running container:

	```bash
	docker logs <container>
	```

- Open an interactive shell inside a running container:

	```bash
	docker exec -it <container> bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
