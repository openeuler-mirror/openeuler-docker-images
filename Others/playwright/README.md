# Quick reference

- The official Playwright docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Playwright | openEuler
Current Playwright docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Playwright is a framework for web automation and testing. It drives Chromium, Firefox, and WebKit with a single API — in your tests, in your scripts, and as a tool for AI agents.

Learn more on [Fast and reliable end-to-end testing for modern web apps | Playwright](https://playwright.dev/).

# Supported tags and respective Dockerfile links
The tag of each `playwright` docker image is consist of the version of `playwright` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[1.66.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/playwright/1.66.0/24.03-lts-sp4/Dockerfile) | Playwright 1.66.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/playwright` image from docker

	```bash
	docker pull openeuler/playwright:{Tag}
	```

- Display the installed Playwright version

	```bash
	docker run --rm --ipc=host openeuler/playwright:{Tag} playwright --version
	```

- Run with an interactive shell

	You can also start the container with an interactive shell to use Playwright.
	```bash
	docker run -it --rm --ipc=host openeuler/playwright:{Tag} bash
	```

- Run a Playwright script

	Create a `screenshot.js` file in the current directory:
	```javascript
	const { chromium } = require('playwright');

	(async () => {
	  const browser = await chromium.launch();
	  const page = await browser.newPage();
	  await page.goto('https://playwright.dev/');
	  await page.screenshot({ path: 'screenshot.png' });
	  await browser.close();
	})();
	```

	Then run it in the container:
	```bash
	docker run --rm --ipc=host -v "$PWD":/workspace -w /workspace openeuler/playwright:{Tag} node screenshot.js
	```

- Start a long-running container for exploration

	```bash
	docker run -dit --name my-playwright --ipc=host openeuler/playwright:{Tag} bash
	```

- View the container logs

	```bash
	docker logs -f my-playwright
	```

- Exec into a running container

	```bash
	docker exec -it my-playwright bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
