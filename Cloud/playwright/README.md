# Quick reference

- The official Playwright docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Playwright | openEuler
Current Playwright images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Playwright is a framework for web automation and testing. It drives Chromium, Firefox, and WebKit with a single API — in your tests, in your scripts, and as a tool for AI agents.

Read more on [Fast and reliable end-to-end testing for modern web apps | Playwright](https://playwright.dev/).

# Supported tags and respective Dockerfile links
The tag of each `playwright` docker image is consist of the version of `playwright` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.66.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Cloud/playwright/1.66.0/24.03-lts-sp4/Dockerfile) | Playwright 1.66.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.66.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Cloud/playwright/1.66.1/24.03-lts-sp4/Dockerfile) | Playwright 1.66.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/playwright` image from docker

	```
	docker pull openeuler/playwright:{Tag}
	```

- Run with an interactive shell

	```
	docker run -it --rm --ipc=host openeuler/playwright:{Tag} /bin/bash
	```

- Check the installed Playwright version

	```
	docker run --rm openeuler/playwright:{Tag} playwright --version
	```

- Run Playwright tests from your working directory

	```
	docker run --rm --ipc=host -v $(pwd):/workspace -w /workspace openeuler/playwright:{Tag} npx playwright test
	```

- Start the Playwright Server and connect to it

	```
	docker run -d --name playwright-server -p 3000:3000 --init --ipc=host openeuler/playwright:{Tag} playwright run-server --port 3000 --host 0.0.0.0
	```

	Connect to the server from your tests:

	```
	PW_TEST_CONNECT_WS_ENDPOINT=ws://127.0.0.1:3000/ npx playwright test
	```

- View the logs of the Playwright Server container

	```
	docker logs playwright-server
	```

- Open a shell inside the running Playwright Server container

	```
	docker exec -it playwright-server /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
