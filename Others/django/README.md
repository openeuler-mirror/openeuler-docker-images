# Quick reference

- The official Django docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Django | openEuler
Current Django docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Django is a high-level Python web framework that encourages rapid development and clean, pragmatic design.

Learn more on [The web framework for perfectionists with deadlines | Django](https://www.djangoproject.com/).

# Supported tags and respective Dockerfile links
The tag of each `django` docker image is consist of the version of `Django` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[6.1.4-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/django/6.1.4/24.03-lts-sp4/Dockerfile) | Django 6.1.4 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/django` image from docker

	```bash
	docker pull openeuler/django:{Tag}
	```

- Display the installed Django version

	```bash
	docker run --rm openeuler/django:{Tag} django-admin --version
	```

- Create a new Django project in the current directory

	```bash
	docker run --rm -v "$PWD":/workspace -w /workspace openeuler/django:{Tag} django-admin startproject mysite
	```

- Start the Django development server on port 8000

	```bash
	docker run -d --name my-django -p 8000:8000 -v "$PWD":/workspace -w /workspace openeuler/django:{Tag} python3 mysite/manage.py runserver 0.0.0.0:8000
	```

Then open http://127.0.0.1:8000/ in a browser. The development server is intended for local development only; for production deployment, follow the [Django deployment documentation](https://docs.djangoproject.com/en/6.1/howto/deployment/).

- View the container logs

	```bash
	docker logs -f my-django
	```

- To get an interactive shell

	```bash
	docker exec -it my-django bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
