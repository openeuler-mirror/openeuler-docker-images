# Quick reference

- The official minio-py docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Minio-py | openEuler
Current Minio-py docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The MinIO Python Client SDK provides high level APIs to access any MinIO Object Storage or other Amazon S3 compatible service.

The MinIO Python SDK requires Python version 3.7+. You can install the SDK with `pip` or from the `minio/minio-py` GitHub repository.

Learn more on [Data and Memory Foundation for Enterprise AI | MinIO](https://min.io/).

# Supported tags and respective Dockerfile links
The tag of each `minio-py` docker image is consist of the version of `minio-py` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[7.2.20-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Storage/minio-py/7.2.20/24.03-lts-sp4/Dockerfile) | minio-py 7.2.20 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/minio-py` image from docker

	```bash
	docker pull openeuler/minio-py:{Tag}
	```

- Display the installed minio-py version

	```bash
	docker run --rm openeuler/minio-py:{Tag} python3 -c "import minio; print(minio.__version__)"
	```

- Create a MinIO client in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/minio-py:{Tag} python3 -c "
	from minio import Minio
	client = Minio('play.min.io',
	    access_key='Q3AM3UQ867SPQQA43P2F',
	    secret_key='zuf+tfteSlswRu7BJ86wekitnifILbZam1KYY3TG',
	)
	print(client)
	"
	```

- Start a container in the background for interactive use

	```bash
	docker run -d --name my-minio-py openeuler/minio-py:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-minio-py
	```

- To get an interactive shell

	```bash
	docker exec -it my-minio-py python3
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
