# Quick reference

- The official qperf docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# qperf | openEuler
qperf measures bandwidth and latency between two nodes. It can work over TCP/IP as well as the RDMA transports. On one of the nodes, qperf is typically run with no arguments designating it the server node. One may then run qperf on a client node to obtain measurements such as bandwidth, latency and cpu utilization.

Learn more on [qperf](https://github.com/linux-rdma/qperf).

# Supported tags and respective Dockerfile links
The tag of each qperf docker image is consist of the version of qperf and the version of basic image. The details are as follows
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[0.4.11-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/qperf/0.4.11/24.03-lts-sp4/Dockerfile) | qperf 0.4.11 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/qperf` image from docker

	```bash
	docker pull openeuler/qperf:{Tag}
	```

- Check the installed qperf version

	```bash
	docker run --rm openeuler/qperf:{Tag} qperf --version
	```

- Start a qperf server container

	```bash
	docker run -d --name my-qperf -p 19765:19765 openeuler/qperf:{Tag} qperf
	```

- Run a benchmark from another node against the server

	```bash
	docker run --rm openeuler/qperf:{Tag} qperf <server-host> tcp_bw tcp_lat
	```

- View the container logs

	```bash
	docker logs -f my-qperf
	```

- To get an interactive shell

	```bash
	docker exec -it my-qperf bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
