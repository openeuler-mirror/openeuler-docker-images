# Quick reference

- The official Node.js docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# node.js | openEuler
Current node.js docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Node.js is an open-source, cross-platform JavaScript runtime environment.

Learn more on [Node.js — Run JavaScript Everywhere](https://nodejs.org/en/).

# Supported tags and respective Dockerfile links
The tag of each `node.js` docker image is consist of the version of `node.js` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[26.15.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/node.js/26.15.1/24.03-lts-sp4/Dockerfile) | node.js 26.15.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/node.js` image from docker

	```bash
	docker pull openeuler/node.js:{Tag}
	```

- Display the installed Node.js version

	```bash
	docker run --rm openeuler/node.js:{Tag} node --version
	```

- Run a JavaScript program

	```bash
	docker run --rm openeuler/node.js:{Tag} node -e "console.log('Hello, Node.js!')"
	```

- Start a container in the background for interactive use

	```bash
	docker run -d --name my-nodejs openeuler/node.js:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-nodejs
	```

- To get an interactive shell

	```bash
	docker exec -it my-nodejs bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
