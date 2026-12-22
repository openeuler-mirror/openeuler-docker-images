# Quick reference

- The official vLLM-Omni docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative)

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community)

# vLLM-Omni | openEuler

Current vLLM-Omni docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

vLLM-Omni is a framework that extends its support for omni-modality model inference and serving:

- **Omni-modality**: Text, image, audio, video, and action data processing
- **Non-autoregressive Architectures**: extend the AR support of vLLM to Diffusion Transformers (DiT) and other parallel generation models
- **Heterogeneous outputs**: from traditional text generation to multimodal and action outputs

vLLM-Omni is fast with:

- State-of-the-art AR support by leveraging efficient KV cache management from vLLM
- Pipelined stage execution overlapping for high throughput performance
- Fully disaggregation based on OmniConnector and dynamic resource allocation across stages

vLLM-Omni is flexible and easy to use with:

- Heterogeneous pipeline abstraction to manage complex model workflows
- Seamless integration with popular Hugging Face models
- Tensor, pipeline, data and expert parallelism support for distributed inference
- Streaming outputs
- OpenAI-compatible API server
- Full-duplex realtime serving with streaming audio input and output

Learn more on [vLLM-Omni](https://vllm-omni.readthedocs.io/en/latest/).

# Supported tags and respective Dockerfile links

The tag of each vLLM-Omni docker image is consist of the version of vLLM-Omni and the version of basic image. The details are as follows:

| Tags | Currently | Architectures |
|--|--|--|
|[0.34.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/vllm-omni/0.34.0/24.03-lts-sp4/Dockerfile) | vLLM-Omni 0.34.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/vllm-omni` image from docker

	```bash
	docker pull openeuler/vllm-omni:{Tag}
	```

- Verify the vLLM-Omni version

	```bash
	docker run --rm openeuler/vllm-omni:{Tag} python3 -c "import vllm_omni; print(vllm_omni.__version__)"
	```

- Start the OpenAI-compatible API server

	```bash
	docker run --rm --name my-vllm-omni -p 8091:8091 openeuler/vllm-omni:{Tag} vllm serve Qwen/Qwen2.5-Omni-7B --omni --host 0.0.0.0 --port 8091
	```

	The API is served at `http://localhost:8091`, the health endpoint is available at `http://localhost:8091/health`, and the served models are listed at `http://localhost:8091/v1/models`.

- View container logs

	```bash
	docker logs -f my-vllm-omni
	```

- Open an interactive shell

	```bash
	docker exec -it my-vllm-omni /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
