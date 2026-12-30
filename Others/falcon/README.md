# Quick reference

- The official Falcon docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Falcon | openEuler
Current Falcon docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Falcon is a minimalist ASGI/WSGI framework for building mission-critical REST APIs and microservices, with a focus on reliability, correctness, and performance at scale.

When it comes to building HTTP APIs, other frameworks weigh you down with tons of dependencies and unnecessary abstractions. Falcon cuts to the chase with a clean design that embraces HTTP and the REST architectural style.

Learn more on [Falcon | The minimal, fast, and secure web framework for Python](https://falconframework.org/).

# Supported tags and respective Dockerfile links
The tag of each `falcon` docker image is consist of the version of `falcon` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[4.4.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/falcon/4.4.0/24.03-lts-sp4/Dockerfile) | Falcon 4.4.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/falcon` image from docker

	```bash
	docker pull openeuler/falcon:{Tag}
	```

- Display the installed Falcon version

	```bash
	docker run --rm openeuler/falcon:{Tag} python3 -c "import falcon; print(falcon.__version__)"
	```

- Start a Falcon WSGI application on port 8000

	```bash
	docker run -d --name my-falcon -p 8000:8000 openeuler/falcon:{Tag} python3 -c "
	from wsgiref.simple_server import make_server
	import falcon

	class ThingsResource:
	    def on_get(self, req, resp):
	        resp.content_type = falcon.MEDIA_TEXT
	        resp.text = 'Hello, Falcon!'

	app = falcon.App()
	app.add_route('/things', ThingsResource())
	make_server('', 8000, app).serve_forever()
	"
	```

- Query the running application

	```bash
	curl http://127.0.0.1:8000/things
	```

- View the container logs

	```bash
	docker logs -f my-falcon
	```

- To get an interactive shell

	```bash
	docker exec -it my-falcon bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
