# Quick reference

- The official seaweedfs docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitee.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitee.com/openeuler/cloudnative), [openEuler](https://gitee.com/openeuler/community).

# seaweedfs | openEuler
Current seaweedfs docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

SeaweedFS is a fast distributed storage system for blobs, objects, files, and data lake, for billions of files! Blob store has O(1) disk seek, cloud tiering.

# Supported tags and respective Dockerfile links
The tag of each `seaweedfs` docker image is consist of the version of `seaweedfs` and the version of basic image. The details are as follows

| Tag                                                                                                                               | Currently                                 | Architectures |
|-----------------------------------------------------------------------------------------------------------------------------------|-------------------------------------------|---------------|
|[4.03-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/24.03-lts-sp4/24.03-lts-sp4/Dockerfile) | seaweedfs 4.03 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[4.03-oe2403sp2](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/4.03/24.03-lts-sp2/Dockerfile) | seaweedfs 4.03 on openEuler 24.03-LTS-SP2 | amd64, arm64 |
|[3.99-oe2403sp2](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/3.99/24.03-lts-sp2/Dockerfile) | seaweedfs 3.99 on openEuler 24.03-LTS-SP2 | amd64, arm64 |
|[4.56-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/4.56/24.03-lts-sp4/Dockerfile) | seaweedfs 4.56 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[4.57-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/4.57/24.03-lts-sp4/Dockerfile) | seaweedfs 4.57 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[4.58-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/4.58/24.03-lts-sp4/Dockerfile) | seaweedfs 4.58 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[4.59-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/4.59/24.03-lts-sp3/Dockerfile) | seaweedfs 4.59 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[4.59-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/4.59/22.03-lts-sp4/Dockerfile) | seaweedfs 4.59 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[4.59-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/4.59/24.03-lts-sp4/Dockerfile) | seaweedfs 4.59 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[3.97-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/3.97/24.03-lts-sp1/Dockerfile) | seaweedfs 3.97 on openEuler 24.03-LTS-SP1 | amd64, arm64 |
|[4.59-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/4.59/24.03-lts-sp1/Dockerfile) | seaweedfs 4.59 on openEuler 24.03-LTS-SP1 | amd64, arm64 |
| [3.85-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/3.85/24.03-lts-sp1/Dockerfile) | seaweedfs 3.85 on openEuler 24.03-LTS-SP1 | amd64, arm64  |
|[3.99-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/seaweedfs/3.99/24.03-lts-sp4/Dockerfile) | seaweedfs 3.99 on openEuler 24.03-lts-sp4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/seaweedfs` image from docker

	```bash
	docker pull openeuler/seaweedfs:{Tag}
	```

- Start a seaweedfs instance

    ```
    docker run -it --rm openeuler/seaweedfs:{Tag}
    ```
    The `openeuler/seaweedfs` image is used to verify the integration between the upstream seaweedfs version and openEuler. 

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
