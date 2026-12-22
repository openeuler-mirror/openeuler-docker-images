# Quick reference

- The official bcrypt docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# bcrypt | openEuler
Current bcrypt docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Acceptable password hashing for your software and your servers (but you should really use argon2id or scrypt).

Learn more on [GitHub - pyca/bcrypt: Modern(-ish) password hashing for your software and your servers](https://github.com/pyca/bcrypt).

# Supported tags and respective Dockerfile links
The tag of each `bcrypt` docker image is consist of the version of `bcrypt` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[5.1.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/bcrypt/5.1.0/24.03-lts-sp4/Dockerfile) | bcrypt 5.1.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/bcrypt` image from docker

	```bash
	docker pull openeuler/bcrypt:{Tag}
	```

- Run a container to hash and check a password

	```bash
	docker run --rm openeuler/bcrypt:{Tag} python3 -c "import bcrypt; password = b'super secret password'; hashed = bcrypt.hashpw(password, bcrypt.gensalt()); assert bcrypt.checkpw(password, hashed); print(hashed.decode())"
	```

- Start a container named `my-bcrypt`

	```bash
	docker run -dit --name my-bcrypt openeuler/bcrypt:{Tag} bash
	```

- View the container logs

	```bash
	docker logs -f my-bcrypt
	```

- To get an interactive shell

	```bash
	docker exec -it my-bcrypt bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
