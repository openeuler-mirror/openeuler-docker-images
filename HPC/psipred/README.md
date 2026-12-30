# Quick reference
- The official psipred docker image.
- Maintained by: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative), [openEuler](https://atomgit.com/openeuler/community).

# psipred | openEuler
PSIPRED is a simple and accurate protein secondary structure prediction method, incorporating two feed-forward neural networks which perform an analysis on output obtained from PSI-BLAST (Position Specific Iterated - BLAST). PSIPRED V4.0 is supplied in source code form and provides:
- PSIPRED protein secondary structure prediction program.
- A tcsh script `runpsipred` for running PSI-BLAST and PSIPRED.
- A tcsh script `runpsipred_single` for single-sequence prediction.
- Neural network weight data files and an example sequence.
Learn more at [PSIPRED](https://github.com/psipred/psipred).

# Supported tags and respective Dockerfile links
The tag of each psipred docker image is consist of the version of psipred and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[4.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/psipred/4.0/24.03-lts-sp4/Dockerfile) | psipred 4.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the psipred docker image from DockerHub:
```docker pull openeuler/psipred:{Tag}```
- Run the Docker container to launch the psipred environment.
```docker run -it openeuler/psipred:{Tag}```
- Verify the installation inside the container:
```runpsipred_single /opt/psipred/example/example.fasta```
- View the container logs:
```docker logs <container_id>```
- Execute commands inside the running container:
```docker exec -it <container_id> /bin/bash```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
