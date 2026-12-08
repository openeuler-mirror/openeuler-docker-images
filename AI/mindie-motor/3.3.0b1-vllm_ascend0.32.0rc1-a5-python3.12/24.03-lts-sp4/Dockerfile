# Self-contained Dockerfile for mindie-motor:3.3.0b1-vllm_ascend0.32.0rc1-a5-python3.12-oe2403sp4
#
# Base image: quay.io/ascend/vllm-ascend:v0.32.0rc1-a5-openeuler
# Target platform: linux/amd64, linux/arm64
# Source repo: https://gitcode.com/Ascend/MindIE-Motor.git
# Source commit: 74395e120d2a8702394c9a1da7095a109e20f47f  ("3.3.0改3.3.0b1")
#
# Build (build context is this directory; no local MindIE-Motor checkout required):
#   cd 3.3.0b1-vllm_ascend0.32.0rc1-a5-python3.12/24.03-lts-sp4
#   docker build --network=host \
#       -t mindie-motor:3.3.0b1-vllm_ascend0.32.0rc1-a5-python3.12-oe2403sp4 .
#
# Notes:
# 1. Upstream ships per-release Dockerfiles under
#    docker/mindie-motor-vllm/<tag>/; there is no directory for 3.3.0b1 yet, so
#    this file is derived from the published 3.2.0b1 one, with the version,
#    commit, base image and mindstudio-probe (26.0.0) updated for 3.3.0b1.
#    Upstream keeps motor.__version__ at 3.1.0 across its 3.x branches, so the
#    build stamps IMAGE_VERSION into that constant before packaging; otherwise
#    the image would report a version unrelated to its tag.
# 2. The base image is the official Ascend-published vLLM Ascend image
#    (multi-arch index: arm64 + amd64) on openEuler 24.03, the same base the
#    upstream MindIE-Motor Dockerfile layers on.
# 3. Requires access to quay.io (base image), gitcode.com (source) and
#    repo.huaweicloud.com (Python packages). Behind a proxy, pass it as build
#    args or use --network=host. No Rust download is needed: the base image
#    ships a toolchain and the CI build network cannot reach rsproxy.cn.
# 4. The source commit is pinned through MOTOR_COMMIT and verified after the
#    shallow fetch, so a moved or deleted upstream commit fails the build
#    instead of silently building a different tree. Use
#    --build-arg MOTOR_COMMIT=<sha> to build another revision.
# 5. docker-entrypoint.sh sits next to this Dockerfile and is copied in, so the
#    build needs no BuildKit-only syntax and the script stays lintable.
# 6. gcc, git and the Rust toolchain stay in the final image on purpose: they are
#    needed to build the components above, and deleting them in a later layer
#    would not shrink the image because layers are additive. Keeping them lets
#    the image rebuild or debug what it ships; a slimmer variant would need a
#    multi-stage build.

FROM quay.io/ascend/vllm-ascend:v0.32.0rc1-a5-openeuler

ARG IMAGE_VERSION=3.3.0b1
ARG MOTOR_REPO="https://gitcode.com/Ascend/MindIE-Motor.git"
ARG MOTOR_COMMIT="74395e120d2a8702394c9a1da7095a109e20f47f"
ARG PIP_INDEX_URL=https://repo.huaweicloud.com/repository/pypi/simple

ENV PIP_INDEX_URL=${PIP_INDEX_URL} \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PYTHONDONTWRITEBYTECODE=1

# pciutils: NPU discovery. git: fetch the pinned source. gcc/curl: build
# workload-shm. zeromq-devel + pkgconfig: build kv-conductor.
RUN set -eux; \
    yum install -y \
        pciutils git gcc gcc-c++ make ca-certificates curl zeromq-devel pkgconfig; \
    yum clean all

# build.sh needs a Rust toolchain and skips its own rustup step when one is
# already available. The base image ships cargo/rustc on PATH, so use that:
# fetching a fresh toolchain would require rsproxy.cn, which the CI build
# network cannot reach (SSL connection timeout).
RUN set -eux; \
    command -v cargo; \
    command -v rustc; \
    cargo --version; \
    rustc --version

# Shallow-fetch only the pinned commit, then assert it is the commit that was
# actually checked out.
RUN set -eux; \
    git init /opt/MindIE-Motor; \
    git -C /opt/MindIE-Motor fetch --depth 1 "${MOTOR_REPO}" "${MOTOR_COMMIT}"; \
    git -C /opt/MindIE-Motor checkout FETCH_HEAD; \
    test "$(git -C /opt/MindIE-Motor rev-parse HEAD)" = "${MOTOR_COMMIT}"; \
    rm -rf /opt/MindIE-Motor/.git

WORKDIR /opt/MindIE-Motor

RUN set -eux; \
    # Upstream never bumps motor.__version__ (still 3.1.0 on every 3.x branch),
    # so stamp the released version into the package before building it.
    sed -i "s/^__version__ = .*/__version__ = \"${IMAGE_VERSION}\"/" motor/__init__.py; \
    grep -n '^__version__' motor/__init__.py; \
    pip install --no-cache-dir -r requirements.txt; \
    bash build.sh; \
    pip install --no-cache-dir --force-reinstall --no-deps dist/motor*.whl; \
    test "$(python -P -c 'from importlib.metadata import version; print(version("motor"))')" = "${IMAGE_VERSION}"; \
    # -P: do not prepend WORKDIR to sys.path, so this asserts the site-packages
    # install rather than motor/ from the cloned source tree.
    python -P -c "from pathlib import Path; import motor.coordinator.workload_shm_rs as p; lib=Path(p.__file__).resolve().parent/'lib'/'libmindie_workload_shm.so'; assert lib.is_file() and lib.stat().st_size>0, lib"; \
    python -P -c "from pathlib import Path; import motor; bin=Path(motor.__file__).resolve().parent/'kv_conductor'/'bin'/'kv-conductor'; assert bin.is_file() and bin.stat().st_size>0, bin"; \
    rm -rf build/ motor.egg-info/ dist/ \
        motor/coordinator/workload_shm_rs/target motor/kv_conductor/target

RUN set -eux; \
    cd examples/features/observability; \
    pip install --no-cache-dir -r requirements.txt; \
    bash build.sh; \
    pip install --no-cache-dir --force-reinstall --no-deps dist/ccae_reporter-*.whl; \
    rm -rf build/ dist/ ccae_reporter.egg-info/

# msprobe (MindStudio precision debugging toolkit) from PyPI. Pinned to the
# version shipped in the published 3.3.0b1 image (26.0.0), not 3.2.0b1's 26.1.0.
RUN set -eux; \
    pip install --no-cache-dir mindstudio-probe==26.0.0; \
    python -P -c "from importlib.metadata import version; print(version('mindstudio-probe'))"; \
    command -v msprobe

RUN set -eux; \
    mkdir -p /tmp/motor; \
    mv /opt/MindIE-Motor/examples /tmp/motor/; \
    ls -l /tmp/motor/examples; \
    rm -rf /tmp/motor/examples/features/fault_tolerance/ras_monitor; \
    ls -l /tmp/motor/examples/features/fault_tolerance; \
    find /tmp -mindepth 1 -maxdepth 1 ! -name "motor" -exec rm -rf {} +

WORKDIR /workspace

RUN printf '%s\n' \
    "Version: ${IMAGE_VERSION}" \
    "Container image Copyright (c) 2026, Huawei Technologies Co., Ltd. All rights reserved." \
    "This container image and its contents are governed by the Huawei Container License Agreement (\"License\"). By pulling and using the container, you accept the terms and conditions of this License." \
    "A copy of this License is made available in this container at: https://www.hiascend.com/en/legal/ascendhub-download" \
    "Note: You agree and undertake that when using Huawei or third-party software in this image, you will comply with the license agreement of the corresponding Huawei or third-party software." \
    > /workspace/agreement.txt

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod 755 /usr/local/bin/docker-entrypoint.sh

# The CANN env scripts ship as mode 751 (execute-only for "other"). The image
# runs as root by default, but make them world-readable so that running with
# --user motor (plus --group-add for the NPU devices) still works.
RUN set -eux; \
    chmod a+r /usr/local/Ascend/ascend-toolkit/set_env.sh \
              /usr/local/Ascend/cann-*/share/info/ascendnpu-ir/bin/set_env.sh \
              /usr/local/Ascend/nnal/atb/set_env.sh

# Provide an unprivileged identity for users who want to opt out of root with
# --user motor. The default stays root: every other Ascend image in this repo
# runs as root, and the NPU device nodes are group-owned by the host driver
# group, which a non-root user must be added to explicitly.
RUN set -eux; useradd --system --create-home --shell /bin/bash motor; chown motor:motor /workspace

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["/bin/bash"]
