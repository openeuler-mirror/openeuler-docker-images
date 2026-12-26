# Quick reference

- The official rasdaemon docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# rasdaemon | openEuler
Current rasdaemon docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

RAS Daemon (rasdaemon) monitors Linux kernel trace events related to Reliability, Availability, and Serviceability (RAS) errors.

Although it is a general-purpose tool, its primary goal is to improve the availability of systems used in data centers, including - but not limited to - high-performance computing (HPC), server farms, and cloud service environments.

It reports decoded events through syslog or journald, makes them available to consumer applications and supports recording them in SQL databases and reporting them through ABRT.

Learn more on [RAS Daemon 1.0.1 documentation](https://mchehab.github.io/rasdaemon/).

# Supported tags and respective Dockerfile links
The tag of each rasdaemon docker image is consist of the version of rasdaemon and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[1.0.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/rasdaemon/1.0.1/24.03-lts-sp4/Dockerfile) | rasdaemon 1.0.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/rasdaemon` image from docker
	```
	docker pull openeuler/rasdaemon:{Tag}
	```

- Run rasdaemon in the foreground and record events to the SQLite database
	```
	docker run -d --name rasdaemon --privileged -v /sys/kernel/tracing:/sys/kernel/tracing -v /var/lib/rasdaemon:/var/lib/rasdaemon openeuler/rasdaemon:{Tag}
	```

- View container logs
	```
	docker logs -f rasdaemon
	```

- Enter the container with an interactive shell
	```
	docker exec -it rasdaemon bash
	```

- Check recorded errors
	```
	docker exec -it rasdaemon ras-mc-ctl db --errors
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
