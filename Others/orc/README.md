# Quick reference

- The official orc docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

- Learn more on [Apache ORC • High-Performance Columnar Storage for Hadoop](https://orc.apache.org/).

# orc | openEuler
Current orc docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

ORC is a self-describing type-aware columnar file format designed for Hadoop workloads. It is optimized for large streaming reads, but with integrated support for finding required rows quickly. Storing data in a columnar format lets the reader read, decompress, and process only the values that are required for the current query. Because ORC files are type-aware, the writer chooses the most appropriate encoding for the type and builds an internal index as the file is written. Predicate pushdown uses those indexes to determine which stripes in a file need to be read for a particular query and the row indexes can narrow the search to a particular set of 10,000 rows. ORC supports the complete set of types in Hive, including the complex types: structs, lists, maps, and unions.

This project includes both a Java library and a C++ library for reading and writing the _Optimized Row Columnar_ (ORC) file format. The C++ and Java libraries are completely independent of each other and will each read all versions of ORC files.

# Supported tags and respective Dockerfile links
The tag of each orc docker image is consist of the version of orc and the version of basic image. The details are as follows

| Tag                                                                                                                            | Currently                            | Architectures |
|--------------------------------------------------------------------------------------------------------------------------------|--------------------------------------|---------------|
|[2.3.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/orc/2.3.1/24.03-lts-sp4/Dockerfile) | orc 2.3.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/orc` image from docker

	```bash
	docker pull openeuler/orc:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --name my-orc openeuler/orc:{Tag} bash
	```

- Display the metadata of an ORC file

	`orc-metadata` displays the metadata of the ORC file as a JSON document. With the verbose option additional information about the layout of the file is also printed.

	```bash
	orc-metadata [ -v ] [ --raw ] <filename>
	```

- Display the contents of an ORC file

	`orc-contents` displays the contents of the ORC file as a JSON document. With the columns argument only the selected columns are printed.

	```bash
	orc-contents [ options ] <filename>
	```

- Check container logs

	```bash
	docker logs my-orc
	```

- Exec into a running container

	```bash
	docker exec -it my-orc bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
