# Quick reference

- The official MongoDB docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# MongoDB | openEuler
Current MongoDB docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Welcome to MongoDB!

Components:

- `mongod` - The database server.

- `mongos` - Sharding router.

Learn more on [MongoDB | The Intelligent Data Platform for the AI Era | MongoDB](https://www.mongodb.com/).

# Supported tags and respective Dockerfile links
The tag of each `mongodb` docker image is consist of the version of `mongodb` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|--|--|--|
|[9.0.9-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Database/mongodb/9.0.9/24.03-lts-sp4/Dockerfile) | MongoDB 9.0.9 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/mongodb` image from docker

	```bash
	docker pull openeuler/mongodb:{Tag}
	```

- Start a MongoDB instance

	```bash
	docker run -d --name my-mongodb -p 27017:27017 -v /path/to/data:/data/db openeuler/mongodb:{Tag}
	```
	After the instance `my-mongodb` is started, access the MongoDB service through `localhost:27017`.

- View container running logs

	```bash
	docker logs -f my-mongodb
	```

- To get an interactive shell

	```bash
	docker exec -it my-mongodb mongosh
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
