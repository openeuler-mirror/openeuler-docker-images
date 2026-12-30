# Quick reference
- The official Canu docker image.
- Maintained by: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative), [openEuler](https://atomgit.com/openeuler/community).

# Canu | openEuler
Canu is a fork of the [Celera Assembler](http://wgs-assembler.sourceforge.net/wiki/index.php?title=Main_Page), designed for high-noise single-molecule sequencing (such as the PacBio RS II/Sequel or Oxford Nanopore MinION).
Canu is a hierarchical assembly pipeline which runs in four steps:
- Detect overlaps in high-noise sequences using MHAP
- Generate corrected sequence consensus
- Trim corrected sequences
- Assemble trimmed corrected sequences
Learn more at [Canu](https://github.com/marbl/canu).

# Supported tags and respective Dockerfile links
The tag of each Canu docker image is consist of the version of Canu and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/canu/2.3/24.03-lts-sp4/Dockerfile) | Canu 2.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the Canu docker image from DockerHub:
```
docker pull openeuler/canu:{Tag}
```
- Run the Docker container to launch the Canu environment:
```
docker run -it openeuler/canu:{Tag}
```
- Check the container logs:
```
docker logs -f <container_name>
```
- Open a shell inside the running container:
```
docker exec -it <container_name> /bin/bash
```
- Verify the installation inside the container:
```
canu -version
```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://atomgit.com/openeuler/openeuler-docker-images).
