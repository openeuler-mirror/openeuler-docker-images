# Quick reference

- The official Tornado docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Tornado | openEuler
Current Tornado docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Tornado is a Python web framework and asynchronous networking library, originally developed at FriendFeed. By using non-blocking network I/O, Tornado can scale to tens of thousands of open connections, making it ideal for long polling, WebSockets, and other applications that require a long-lived connection to each user.

Learn more on [Tornado Web Server — Tornado 6.6.2 documentation](https://www.tornadoweb.org/en/stable/).

# Supported tags and respective Dockerfile links
The tag of each `tornado` docker image is consist of the version of `Tornado` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[6.6.2-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/tornado/6.6.2/24.03-lts-sp4/Dockerfile) | Tornado 6.6.2 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/tornado` image from docker

	```bash
	docker pull openeuler/tornado:{Tag}
	```

- Display the installed Tornado version

	```bash
	docker run --rm openeuler/tornado:{Tag} python3 -c "import tornado; print(tornado.version)"
	```

- Run a Hello, world application

	```bash
	docker run -d --name my-tornado -p 8888:8888 openeuler/tornado:{Tag} python3 -c "
	import asyncio
	import tornado

	class MainHandler(tornado.web.RequestHandler):
	    def get(self):
	        self.write('Hello, world')

	def make_app():
	    return tornado.web.Application([(r'/', MainHandler)])

	async def main():
	    app = make_app()
	    app.listen(8888)
	    await asyncio.Event().wait()

	if __name__ == '__main__':
	    asyncio.run(main())
	"
	```

Then open http://127.0.0.1:8888/ in a browser.

- View the container logs

	```bash
	docker logs -f my-tornado
	```

- To get an interactive shell

	```bash
	docker exec -it my-tornado python3
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
