# Quick reference

- Upstream project: [MindIE-Motor](https://gitcode.com/Ascend/MindIE-Motor.git)
- Published images: [AscendHub mindie-motor](https://www.hiascend.com/developer/ascendhub/detail/f1690465f39847a8b0a1f9e5b36a03c4)
- Inference engine: [vLLM Ascend](https://gitcode.com/Ascend/vllm-ascend)
- Maintained by: [openEuler CloudNative SIG](https://gitee.com/openeuler/cloudnative)
- Where to get help: [openEuler CloudNative SIG](https://gitee.com/openeuler/cloudnative), [openEuler](https://gitee.com/openeuler/community)

# mindie-motor | openEuler

Current mindie-motor docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

MindIE-Motor is an inference service orchestration framework for Ascend NPUs. It provides P/D (prefill/decode) disaggregated serving, elastic scaling, and KV-cache management on top of vLLM Ascend, and is managed on Kubernetes via InferServiceSet custom resources.

This image contains MindIE-Motor 3.3.0b1, vLLM Ascend 0.32.0rc1, CANN 9.2.1 and Python 3.12 on openEuler 24.03-LTS-SP4 (amd64, arm64).

Note: the build stamps the image version into the Python package, so `pip show motor` reports 3.3.0b1. Upstream's `motor.__version__` is stale (still 3.1.0 on every 3.x branch), which is why the Dockerfile rewrites it before packaging.

# Supported tags and respective Dockerfile links

The tag of each mindie-motor docker image is composed of the versions of MindIE-Motor, vLLM Ascend, the Ascend platform, Python and the base openEuler image:

| Tags | Currently | Architectures |
|--|--|--|
| [3.3.0b1-vllm_ascend0.32.0rc1-a5-python3.12-oe2403sp4](https://atomgit.com/openeuler/openeuler-docker-images/blob/master/AI/mindie-motor/3.3.0b1-vllm_ascend0.32.0rc1-a5-python3.12/24.03-lts-sp4/Dockerfile) | MindIE-Motor 3.3.0b1 (vLLM Ascend 0.32.0rc1, CANN 9.2.1, Python 3.12) on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

Run the container on an Ascend host with the NPU devices and driver mounted (see the [cann](https://atomgit.com/openeuler/openeuler-docker-images/tree/master/AI/cann) image for the full device mount reference):

```bash
docker pull openeuler/mindie-motor:{Tag}

docker run --rm -it \
    --device /dev/davinci0 \
    --device /dev/davinci_manager \
    --device /dev/devmm_svm \
    --device /dev/hisi_hdc \
    -v /usr/local/Ascend/driver/lib64/:/usr/local/Ascend/driver/lib64/ \
    -v /usr/local/Ascend/driver/version.info:/usr/local/Ascend/driver/version.info \
    openeuler/mindie-motor:{Tag}
```

The image default entrypoint loads the Ascend environment and then executes the container command. It runs as root by default, like the other Ascend images in this repository; the NPU device nodes are owned by the host driver group, so a non-root identity needs both the group and the device permissions. To run unprivileged:

```bash
docker run --rm -it \
    --user motor --group-add "$(getent group HwHiAiUser | cut -d: -f3)" \
    --device /dev/davinci0 ... \
    openeuler/mindie-motor:{Tag}
```

P/D roles (coordinator / prefill / decode / controller) are selected at deployment time via environment and startup scripts, typically by the MindIE-Motor deployer with MindCluster InferServiceSet resources on Kubernetes.

# Question and answering

- [openeuler-docker-images issues](https://atomgit.com/openeuler/openeuler-docker-images/issues)
- [MindIE-Motor issues](https://gitcode.com/Ascend/MindIE-Motor/issues)
