# Quick reference

- The official pgGraph docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# pgGraph | openEuler
Current pgGraph docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

pgGraph is a PostgreSQL extension for running graph search, traversal, shortest path, and relationship queries directly against ordinary PostgreSQL tables.

Your tables stay the source of truth. pgGraph builds a derived graph index and lets you query it from SQL using functions in the `graph` schema.

Learn more on [pgGraph | pgGraph](https://docs.evokoa.com/pggraph/).

# Supported tags and respective Dockerfile links
The tag of each `pggraph` docker image is consist of the version of `pggraph` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.2.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Database/pggraph/1.2.1/24.03-lts-sp4/Dockerfile) | pgGraph 1.2.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/pggraph` image from docker

	```bash
	docker pull openeuler/pggraph:{Tag}
	```

- Run the pgGraph instance

	```bash
	docker run -d --name pggraph -e POSTGRES_PASSWORD=postgres -e POSTGRES_DB=graph -p 5432:5432 openeuler/pggraph:{Tag}
	```

- Run with persistent storage

	As follows, this will create a docker volume and start a pgGraph container with the volume mounted on the data directory.
	```bash
	docker volume create pggraph_data
	docker run -d --name pggraph -e POSTGRES_PASSWORD=postgres -e POSTGRES_DB=graph -p 5432:5432 --volume pggraph_data:/var/lib/pgsql/data openeuler/pggraph:{Tag}
	```

- Verify the installed extensions

	```bash
	docker exec pggraph psql -U postgres -d graph -c "SELECT extname, extversion FROM pg_extension WHERE extname IN ('graph', 'pg_cron');"
	```

- Connect to the pgGraph instance

	```bash
	psql -h localhost -U postgres -d graph
	```

- View container running logs

	```bash
	docker logs -f pggraph
	```

- To get an interactive shell

	```bash
	docker exec -it pggraph /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
