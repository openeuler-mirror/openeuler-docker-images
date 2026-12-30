# Quick reference

- The official Bowtie 2 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community)

# Bowtie2 | openEuler

Bowtie 2 is an ultrafast and memory-efficient tool for aligning sequencing reads to long reference sequences. It is particularly good at aligning reads of about 50 up to 100s or 1,000s of characters, and particularly good at aligning to relatively long (e.g. mammalian) genomes. Bowtie 2 indexes the genome with an FM Index to keep its memory footprint small: for the human genome, its memory footprint is typically around 3.2 GB. Bowtie 2 supports gapped, local, and paired-end alignment modes.

Learn more at [Bowtie 2](https://github.com/BenLangmead/bowtie2).

# Supported tags and respective Dockerfile links

- 2.5.5-oe2403sp4: Bowtie 2 2.5.5, openEuler 24.03-LTS-SP4

| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.5.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/bowtie2/2.5.5/24.03-lts-sp4/Dockerfile) | Bowtie 2 2.5.5 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.

- Pull the image from DockerHub:
```shell
docker pull openeuler/bowtie2:{Tag}
```

- Run the container:
```shell
docker run -dit --name my-bowtie2 openeuler/bowtie2:{Tag}
```

- View the container logs:
```shell
docker logs -f my-bowtie2
```

- Open an interactive shell inside the container:
```shell
docker exec -it my-bowtie2 /bin/bash
```

- Verify the installation inside the container:
```shell
bowtie2 --version
```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
