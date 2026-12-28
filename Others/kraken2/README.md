# Quick reference

- The official kraken2 docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# kraken2 | openEuler

Current kraken2 docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The second version of the Kraken taxonomic sequence classification system

Learn more on [GitHub - DerrickWood/kraken2: The second version of the Kraken taxonomic sequence classification system · GitHub](https://github.com/DerrickWood/kraken2).

# Supported tags and respective Dockerfile links

The tag of each `kraken2` docker image is consist of the version of `kraken2` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.17.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/kraken2/2.17.2/24.03-lts-sp4/Dockerfile) | kraken2 2.17.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/kraken2` image from docker

	```bash
	docker pull openeuler/kraken2:{Tag}
	```

- Display the Kraken 2 command line help

	```bash
	docker run --rm openeuler/kraken2:{Tag} kraken2 --help
	```

- Classify sequences with an existing database

	Place the database directory `$DBNAME` and `seqs.fa` in the current directory and run:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/kraken2:{Tag} \
	    kraken2 --db "$DBNAME" seqs.fa
	```

	Output is sent to standard output by default. To write the classification output to a file, use `--output`:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/kraken2:{Tag} \
	    kraken2 --db "$DBNAME" --output output.txt seqs.fa
	```

- Build the standard Kraken 2 database

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/kraken2:{Tag} \
	    kraken2-build --standard --db "$DBNAME"
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-kraken2 openeuler/kraken2:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-kraken2
	```

- To get an interactive shell

	```bash
	docker exec -it my-kraken2 bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
