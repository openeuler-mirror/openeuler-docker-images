# Quick reference

- The openEuler torchaudio docker image.

- Maintained by: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://atomgit.com/openeuler/cloudnative), [openEuler](https://atomgit.com/openeuler/community).

# audio | openEuler
The aim of torchaudio is to apply PyTorch to the audio domain. By supporting PyTorch, torchaudio follows the same philosophy of providing strong GPU acceleration, having a focus on trainable features through the autograd system, and having consistent style (tensor names and dimension names). Therefore, it is primarily a machine learning library and not a general signal processing library. The benefits of PyTorch can be seen in torchaudio through having all the computations be through PyTorch operations which makes it easy to use and feel like a natural extension.

Learn more on [Torchaudio Documentation](https://pytorch.org/audio/2.11/).

# Supported tags and respective Dockerfile links
The tag of each torchaudio docker image is consist of the version of torchaudio and the version of basic image. The details are as follows
| Tags | Currently | Architectures |
|--|--|--|
|[2.11.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/audio/2.11.1/24.03-lts-sp4/Dockerfile) | torchaudio 2.11.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[2.11.1-oe2403sp5](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/audio/2.11.1/24.03-lts-sp5/Dockerfile) | torchaudio 2.11.1 on openEuler 24.03-lts-sp5 | amd64, arm64 |

# Usage

- Pull the `openeuler/audio` image from docker

	```bash
	docker pull openeuler/audio:{Tag}
	```

- Start a container and run Python

	```bash
	docker run -it --name my-audio openeuler/audio:{Tag} python3
	```

- Use torchaudio in Python

	```python
	import torch
	import torchaudio

	print(torch.__version__)
	print(torchaudio.__version__)
	```

- View the container logs

	```bash
	docker logs my-audio
	```

- Open an interactive shell in the running container

	```bash
	docker exec -it my-audio /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://atomgit.com/openeuler/openeuler-docker-images).
