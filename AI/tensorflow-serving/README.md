# Quick reference

- The official TensorFlow Serving docker image.

- Maintained by: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative), [openEuler](https://atomgit.com/openeuler/community).

# tensorflow-serving | openEuler

Current TensorFlow Serving docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

TensorFlow Serving is a flexible, high-performance serving system for machine learning models, designed for production environments. It deals with the inference aspect of machine learning, taking models after training and managing their lifetimes, providing clients with versioned access via a high-performance, reference-counted lookup table. TensorFlow Serving provides out-of-the-box integration with TensorFlow models, but can be easily extended to serve other types of models and data.

Learn more on [Serving Models | TFX | TensorFlow](https://www.tensorflow.org/tfx/guide/serving).

# Supported tags and respective Dockerfile links
The tag of each `tensorflow-serving` docker image is consist of the version of `tensorflow-serving` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
|[2.21.0-oe2403sp4](https://atomgit.com/openeuler/openeuler-docker-images/blob/master/AI/tensorflow-serving/2.21.0/24.03-lts-sp4/Dockerfile) | TensorFlow Serving 2.21.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[2.22.0-oe2403sp4](https://atomgit.com/openeuler/openeuler-docker-images/blob/master/AI/tensorflow-serving/2.22.0/24.03-lts-sp4/Dockerfile) | TensorFlow Serving 2.22.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

> The `amd64` image installs the prebuilt `tensorflow_model_server` published in the upstream TensorFlow Serving apt repository. Upstream does not publish an arm64 artifact (no arm64 apt index and the official `tensorflow/serving` image is amd64 only), so the `arm64` image builds the model server from the 2.21.0 release source with Bazel and the hermetic clang toolchain from `rules_ml_toolchain`. The arm64 build is CPU heavy and takes considerably longer than the amd64 one.

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/tensorflow-serving` image from docker

	```bash
	docker pull openeuler/tensorflow-serving:{Tag}
	```

- Run TensorFlow Serving with a SavedModel mounted at `/models/my_model`

	```bash
	docker run -d --name tf-serving \
	  -p 8500:8500 -p 8501:8501 \
	  -v /path/to/my_model:/models/my_model \
	  -e MODEL_NAME=my_model \
	  openeuler/tensorflow-serving:{Tag}
	```

	`MODEL_BASE_PATH` defaults to `/models`, and the server loads
	`${MODEL_BASE_PATH}/${MODEL_NAME}`. Extra arguments are passed straight to
	`tensorflow_model_server`, for example
	`docker run ... openeuler/tensorflow-serving:{Tag} --enable_batching=true`.

- View the container logs

	```bash
	docker logs tf-serving
	```

- Query the served model through the REST API

	```bash
	curl http://localhost:8501/v1/models/my_model
	```

	```bash
	curl -d '{"instances": [1.0, 2.0, 5.0]}' \
	  -X POST http://localhost:8501/v1/models/my_model:predict
	```

- Execute a command in the running container

	```bash
	docker exec -it tf-serving bash
	```

- Show the model server version

	```bash
	docker run --rm openeuler/tensorflow-serving:{Tag} tensorflow_model_server --version
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://atomgit.com/openeuler/openeuler-docker-images).
