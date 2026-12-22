# Quick reference

- The official TypeScript docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# TypeScript | openEuler
Current TypeScript docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

TypeScript is a language for application-scale JavaScript. TypeScript adds optional types to JavaScript that support tools for large-scale JavaScript applications for any browser, for any host, on any OS. TypeScript compiles to readable, standards-based JavaScript.

Learn more on [TypeScript: JavaScript With Syntax For Types.](https://www.typescriptlang.org/).

# Supported tags and respective Dockerfile links
The tag of each `typescript` docker image is consist of the version of `typescript` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[7.1.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/typescript/7.1.2/24.03-lts-sp4/Dockerfile) | typescript 7.1.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/typescript` image from docker

	```bash
	docker pull openeuler/typescript:{Tag}
	```

- Start an interactive container

	```bash
	docker run -it --name my-typescript openeuler/typescript:{Tag} bash
	```

- Compile a TypeScript file

	Create a file named `hello.ts`:

	```ts
	const message: string = "Hello, TypeScript!";
	console.log(message);
	```

	Then compile it with the TypeScript compiler:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/typescript:{Tag} tsc hello.ts
	```

	This compiles `hello.ts` to `hello.js`. To compile and run it with Node.js inside the container:

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/typescript:{Tag} sh -c "tsc hello.ts && node hello.js"
	```

- View container running logs

	```bash
	docker logs -f my-typescript
	```

- To get an interactive shell

	```bash
	docker exec -it my-typescript /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
