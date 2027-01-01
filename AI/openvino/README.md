# Quick reference

- The official OpenVINO docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# OpenVINO | openEuler
Open-source software toolkit for optimizing and deploying deep learning models.

- **Inference Optimization**: Boost deep learning performance in computer vision, automatic speech recognition, generative AI, natural language processing with large and small language models, and many other common tasks.
- **Flexible Model Support**: Use models trained with popular frameworks such as PyTorch, TensorFlow, ONNX, Keras, PaddlePaddle, and JAX/Flax. Directly integrate models built with transformers and diffusers from the Hugging Face Hub using Optimum Intel. Convert and deploy models without original frameworks.
- **Broad Platform Compatibility**: Reduce resource demands and efficiently deploy on a range of platforms from edge to cloud. OpenVINO™ supports inference on CPU (x86, ARM), GPU (Intel integrated & discrete GPU) and AI accelerators (Intel NPU).

Learn more about OpenVINO on [Intel® Distribution of OpenVINO™ Toolkit](https://www.openvino.ai/).

# Supported tags and respective Dockerfile links
The tag of each `OpenVINO` docker image is consist of the complete software stack version. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2026.5.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openvino/2026.5.0/24.03-lts-sp4/Dockerfile) | OpenVINO 2026.5.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[2026.5.0-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/openvino/2026.5.0/24.03-lts-sp5/Dockerfile) | OpenVINO 2026.5.0 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and container startup options based on their requirements.

- Pull the `openeuler/openvino` image from docker

	```bash
	docker pull openeuler/openvino:{Tag}
	```

- Start a container

	```bash
	docker run -it --name my-openvino openeuler/openvino:{Tag} bash
	```

- Container startup options

	| Option | Description |
	|--|--|
	| `--name my-openvino` | Names the container `my-openvino`. |
	| `-it` | Starts the container in interactive mode with a terminal. |
	| `openeuler/openvino:{Tag}` | Specifies the Docker image to run, replace `{Tag}` with the specific version tag. |

- Verify OpenVINO installation

	```bash
	docker run --rm openeuler/openvino:{Tag} python3 -c "import openvino as ov; print(ov.__version__)"
	```

- View container logs

	```bash
	docker logs my-openvino
	```

- To get an interactive shell

	```bash
	docker exec -it my-openvino /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
