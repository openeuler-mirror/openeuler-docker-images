# Quick reference

- The official SoftSV docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# SoftSV | openEuler
Current SoftSV docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

SoftSV is a tool for the detection of small and large deletions, inversions, tandem duplications and translocations from paired-end sequencing data. It uses aberrant paired-end mappings to determine approximative breakpoint regions and refines the breakpoints by analysing soft-clipped sequences for potential split-reads.

Learn more on [SoftSV download | SourceForge.net](https://sourceforge.net/projects/softsv/).

# Supported tags and respective Dockerfile links
The tag of each `softsv` docker image is consist of the version of `softsv` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [1.4.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/softsv/1.4.2/24.03-lts-sp4/Dockerfile) | SoftSV 1.4.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/softsv` image from docker

	```bash
	docker pull openeuler/softsv:{Tag}
	```

- Display the SoftSV help information

	```bash
	docker run --rm openeuler/softsv:{Tag} SoftSV --help
	```

- Run structural variation detection on a coordinate-sorted BAM file with a `.bai` index in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/softsv:{Tag} SoftSV -i alignment.bam -o results
	```

- Run SoftSV on the bundled example dataset

	```bash
	docker run --rm openeuler/softsv:{Tag} SoftSV -i /opt/softsv/example/example.bam -o /tmp -s 450 -d 50
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-softsv openeuler/softsv:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-softsv
	```

- To get an interactive shell

	```bash
	docker exec -it my-softsv bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
