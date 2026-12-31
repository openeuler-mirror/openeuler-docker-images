# Quick reference
- The official SeqKit docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# SeqKit | openEuler
SeqKit - a cross-platform and ultrafast toolkit for FASTA/Q file manipulation. SeqKit provides:
- Easy to install: statically linked executable binaries for multiple platforms (Linux/Windows/macOS, amd64/arm64), light weight and out-of-the-box, no dependencies, no compilation, no configuration.
- Easy to use: seamlessly parsing both FASTA and FASTQ formats, supporting (`gzip`/`xz`/`zstd`/`bzip2`/`lz4` compressed) STDIN/STDOUT and input/output file, easily integrated in pipe.
- Reproducible results (configurable rand seed in `sample` and `shuffle`).
- Supporting custom sequence ID via regular expression.
- Supporting Bash/Zsh autocompletion.
- Versatile commands supported by 39 subcommands.
Learn more at [SeqKit](http://bioinf.shenwei.me/seqkit).

# Supported tags and respective Dockerfile links
The tag of each SeqKit docker image is consist of the version of SeqKit and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[2.14.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/seqkit/2.14.0/24.03-lts-sp4/Dockerfile) | SeqKit 2.14.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the SeqKit docker image from DockerHub:
```docker pull openeuler/seqkit:{Tag}```
- Run the Docker container to launch the SeqKit environment:
```docker run -dit --name my-seqkit openeuler/seqkit:{Tag} sleep infinity```
- View the running container logs:
```docker logs -f my-seqkit```
- Use shell interaction to run SeqKit commands inside the container:
```docker exec -it my-seqkit /bin/bash```
- Check the SeqKit version inside the container:
```docker exec my-seqkit seqkit version```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
