# Quick reference

- The official pgvector docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# pgvector | openEuler
Current pgvector docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Open-source vector similarity search for Postgres

Store your vectors with the rest of your data. Supports:

- exact and approximate nearest neighbor search
- single-precision, half-precision, binary, and sparse vectors
- L2 distance, inner product, cosine distance, L1 distance, Hamming distance, and Jaccard distance
- any [language](https://github.com/pgvector/pgvector#languages) with a Postgres client

Plus [ACID](https://en.wikipedia.org/wiki/ACID) compliance, point-in-time recovery, JOINs, and all of the other [great features](https://www.postgresql.org/about/) of Postgres

Learn more on [pgvector](https://github.com/pgvector/pgvector).

# Supported tags and respective Dockerfile links
The tag of each `pgvector` docker image is consist of the version of `pgvector` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.0.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Database/pgvector/1.0.0/24.03-lts-sp4/Dockerfile) | pgvector 1.0.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/pgvector` image from docker

	```bash
	docker pull openeuler/pgvector:{Tag}
	```

- Start a pgvector instance

	```bash
	docker run -d --name my-pgvector -p 30432:5432 -e POSTGRES_PASSWORD=pgvector@123 openeuler/pgvector:{Tag}
	```

	For large parallel HNSW index builds, consider passing `--shm-size=1g` if you increase `maintenance_work_mem`.

- Enable the extension and create a vector column

	```bash
	docker exec -it my-pgvector psql -U postgres -d postgres -c "CREATE EXTENSION vector;"
	docker exec -it my-pgvector psql -U postgres -d postgres -c "CREATE TABLE items (id bigserial PRIMARY KEY, embedding vector(3));"
	docker exec -it my-pgvector psql -U postgres -d postgres -c "INSERT INTO items (embedding) VALUES ('[1,2,3]'), ('[4,5,6]');"
	docker exec -it my-pgvector psql -U postgres -d postgres -c "SELECT * FROM items ORDER BY embedding <-> '[3,1,2]' LIMIT 5;"
	```

- Container startup options

	| Option | Description |
	|--|--|
	| `-p 30432:5432` | Expose PostgreSQL server on `localhost:30432`. |
	| `-e POSTGRES_PASSWORD=passwd` | Set the password for the superuser which is `postgres` by default. When omitted on first initialization, local trust authentication is used. |
	| `-e POSTGRES_USER=postgres` | Create a new user with superuser privileges. This is used in conjunction with `POSTGRES_PASSWORD`. |
	| `-e POSTGRES_DB=postgres` | Set the name of the default database. |
	| `-e POSTGRES_INITDB_ARGS="--data-checksums"` | Pass arguments to the `postgres initdb` call. |
	| `-e PGDATA=/path/to/location` | Set the location of the database files. The default is `/var/lib/pgsql/data`. |
	| `-v /path/to/persisted/data:/var/lib/pgsql/data` | Persist data instead of initializing a new database every time you launch a new container. |

- View container running logs

	```bash
	docker logs -f my-pgvector
	```

- To get an interactive shell

	```bash
	docker exec -it my-pgvector /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
