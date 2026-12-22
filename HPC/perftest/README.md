# Quick reference

- The official perftest docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# Perftest | openEuler
This is a collection of tests written over uverbs intended for use as a performance micro-benchmark. The tests may be used for HW or SW tuning as well as for functional testing.

The collection contains a set of bandwidth and latency benchmark such as:

- Send        - ib_send_bw and ib_send_lat
- RDMA Read   - ib_read_bw and ib_read_lat
- RDMA Write  - ib_write_bw and ib_write_lat
- RDMA Atomic - ib_atomic_bw and ib_atomic_lat
- Native Ethernet (when working with MOFED2) - raw_ethernet_bw, raw_ethernet_lat

Learn more on [GitHub - linux-rdma/perftest: Infiniband Verbs Performance Tests](https://github.com/linux-rdma/perftest).

# Supported tags and respective Dockerfile links
The tag of each perftest docker image is consist of the version of perftest and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[26.10.10-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/perftest/26.10.10/24.03-lts-sp4/Dockerfile)| Perftest 26.10.10 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/perftest` image from docker

	```bash
	docker pull openeuler/perftest:{Tag}
	```

- Start an interactive container

	```bash
	docker run -it --name my-perftest openeuler/perftest:{Tag}
	```

- Verify the installation inside the container

	```bash
	ib_send_bw --version
	```

- List the available options of a test

	```bash
	ib_send_bw --help
	```

- Run a test between a server and a client (the same options must be passed to both sides)

	```bash
	docker run --rm --network host openeuler/perftest:{Tag} ib_send_bw
	docker run --rm --network host openeuler/perftest:{Tag} ib_send_bw <server IP address>
	```

- Check the logs of the running container

	```bash
	docker logs -f my-perftest
	```

- Open an interactive shell inside the running container

	```bash
	docker exec -it my-perftest bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
