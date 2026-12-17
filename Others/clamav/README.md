# Quick reference

- The official ClamAV docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# ClamAV | openEuler
Current ClamAV docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

ClamAV® is an open source antivirus engine for detecting trojans, viruses, malware & other malicious threats.

ClamAV includes a multi-threaded scanner daemon, command-line utilities for on-demand file scanning and automatic signature updates.

Learn more on [ClamAVNet](https://www.clamav.net/).

# Supported tags and respective Dockerfile links
The tag of each `clamav` docker image is consist of the version of `clamav` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.5.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/clamav/1.5.5/24.03-lts-sp4/Dockerfile) | ClamAV 1.5.5 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/clamav` image from docker

	```bash
	docker pull openeuler/clamav:{Tag}
	```

- Start a ClamAV instance

	```bash
	docker run -d --name my-clamav -p 3310:3310 openeuler/clamav:{Tag}
	```
	The container starts both the `freshclam` signature updater and the `clamd` scanner daemon. On first start, `freshclam` downloads the initial signature database into `/var/lib/clamav`.

- Container startup options

	| Option | Description |
	|--|--|
	| `-p 3310:3310` | Expose the `clamd` TCP service on `localhost:3310`. |
	| `-v /path/to/clamav:/var/lib/clamav` | Persist the virus signature database. |
	| `-v /path/to/config:/etc/clamav` | Mount custom ClamAV configuration files. |
	| `-e CLAMAV_NO_CLAMD=true` | Do not start the `clamd` daemon. |
	| `-e CLAMAV_NO_FRESHCLAMD=true` | Do not start the `freshclam` daemon. |
	| `-e FRESHCLAM_CHECKS=1` | Set the `freshclam` daily update frequency. |

- Verify that `clamd` is responding

	```bash
	docker exec -it my-clamav clamdscan --ping 1
	```

- View container running logs

	```bash
	docker logs -f my-clamav
	```

- To get an interactive shell

	```bash
	docker exec -it my-clamav /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
