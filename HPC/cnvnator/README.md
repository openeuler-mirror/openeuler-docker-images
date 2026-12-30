# Quick reference

- The official cnvnator docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# CNVnator | openEuler
CNVnator is a tool for CNV discovery and genotyping from depth-of-coverage by mapped reads.

Learn more on [GitHub - abyzovlab/CNVnator: a tool for CNV discovery and genotyping from depth-of-coverage by mapped reads · GitHub](https://github.com/abyzovlab/CNVnator).

# Supported tags and respective Dockerfile links
The tag of each `cnvnator` docker image is consist of the version of `cnvnator` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[0.4.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/cnvnator/0.4.1/24.03-lts-sp4/Dockerfile)| CNVnator 0.4.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/cnvnator` image from Docker Hub

	```
	docker pull openeuler/cnvnator:{Tag}
	```

- Start a container and keep it running

	```
	docker run -dit --name my-cnvnator openeuler/cnvnator:{Tag} sleep infinity
	```

- Check the logs of the running container

	```
	docker logs -f my-cnvnator
	```

- Open an interactive shell inside the running container

	```
	docker exec -it my-cnvnator bash
	```

- Verify the installation inside the container

	```
	cnvnator
	```

- Run the upstream CNV calling workflow

	```
	cnvnator -root file.root -tree file.bam -chrom 1 2 3
	cnvnator -root file.root -his 1000 -d dir_with_genome_fa/
	cnvnator -root file.root -stat 1000
	cnvnator -root file.root -partition 1000
	cnvnator -root file.root -call 1000
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
