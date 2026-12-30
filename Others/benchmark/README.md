# Quick reference

- The official Benchmark docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# benchmark | openEuler

Current Benchmark docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

A library to benchmark code snippets, similar to unit tests.

Learn more on [Benchmark | benchmark](https://google.github.io/benchmark/).

# Supported tags and respective Dockerfile links

The tag of each `benchmark` docker image is consist of the version of Google Benchmark and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [1.10.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/benchmark/1.10.0/24.03-lts-sp4/Dockerfile) | Google Benchmark 1.10.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/benchmark` image from docker

	```bash
	docker pull openeuler/benchmark:{Tag}
	```

- Run with an interactive shell

	```bash
	docker run -it --rm --name my-benchmark openeuler/benchmark:{Tag} bash
	```

- Example: compile and run a minimal benchmark

	Create a file named `mybenchmark.cc`:

	```cpp
	#include <benchmark/benchmark.h>

	static void BM_StringCreation(benchmark::State& state) {
	  for (auto _ : state)
	    std::string empty_string;
	}
	BENCHMARK(BM_StringCreation);

	static void BM_StringCopy(benchmark::State& state) {
	  std::string x = "hello";
	  for (auto _ : state)
	    std::string copy(x);
	}
	BENCHMARK(BM_StringCopy);

	BENCHMARK_MAIN();
	```

- Compile the benchmark inside the container

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/benchmark:{Tag} \
	  g++ mybenchmark.cc -std=c++17 -lbenchmark -lpthread -o mybenchmark
	```

- Run the benchmark

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/benchmark:{Tag} ./mybenchmark
	```

- Start a long-running container

	```bash
	docker run -d --name my-benchmark openeuler/benchmark:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-benchmark
	```

- Open an interactive shell in a running container

	```bash
	docker exec -it my-benchmark /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
