# Quick reference

- The official Rspamd docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Rspamd | openEuler
Current Rspamd docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Rspamd is an advanced spam filtering system and email processing framework that allows evaluation of messages by a number of rules including regular expressions, statistical analysis and custom services such as URL black lists. Each message is analysed by Rspamd and given a verdict that might be used by MTA for further processing (e.g. to reject a message, or add a special header indicating spam) along with other information, such as possible DKIM signature or modifications suggested for a message.

Rspamd can act as a Milter allowing direct interaction with popular MTA systems, such as Postfix or Sendmail.

Learn more on the [Rspamd — Email Security System](https://rspamd.com) website.

# Supported tags and respective Dockerfile links
The tag of each `rspamd` docker image is consist of the version of `rspamd` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[4.3.4-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/rspamd/4.3.4/24.03-lts-sp4/Dockerfile) | rspamd 4.3.4 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[4.3.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/rspamd/4.3.5/24.03-lts-sp4/Dockerfile) | rspamd 4.3.5 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[4.3.5-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/rspamd/4.3.5/24.03-lts-sp3/Dockerfile) | rspamd 4.3.5 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[4.3.5-oe2203sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/rspamd/4.3.5/22.03-lts-sp4/Dockerfile) | rspamd 4.3.5 on openEuler 22.03-LTS-SP4 | amd64, arm64 |
|[4.3.5-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/rspamd/4.3.5/24.03-lts-sp1/Dockerfile) | rspamd 4.3.5 on openEuler 24.03-LTS-SP1 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/rspamd` image from docker

	```bash
	docker pull openeuler/rspamd:{Tag}
	```

- Start a rspamd instance

	```bash
	docker run -d --name my-rspamd -p 11332:11332 -p 11333:11333 -p 11334:11334 -v rspamd_data:/var/lib/rspamd openeuler/rspamd:{Tag}
	```

- Container startup options

	| Option | Description |
	|--|--|
	| `-p 11332:11332` | Expose the proxy worker on `localhost:11332`. |
	| `-p 11333:11333` | Expose the normal scanner worker on `localhost:11333`. |
	| `-p 11334:11334` | Expose the controller worker on `localhost:11334`. |
	| `-v rspamd_data:/var/lib/rspamd` | Persist rspamd data in the `rspamd_data` volume. |

- View container running logs

	```bash
	docker logs -f my-rspamd
	```

- To get an interactive shell

	```bash
	docker exec -it my-rspamd /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
