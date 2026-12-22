ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=4.11.0
ARG TARGETARCH

RUN dnf install -y \
      git gcc gcc-c++ make \
      findutils gawk dtc \
      python3-pyelftools python3-cryptography \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN mkdir -p /opt/gcc_arm64le/bin && \
    if [ "${TARGETARCH}" = "amd64" ]; then \
      dnf install -y gcc-cross && \
      dnf clean all && \
      rm -rf /var/cache/dnf && \
      tar xzf /tmp/gcc_arm64le.tar.gz -C /opt && \
      rm -f /tmp/gcc_arm32le.tar.gz /tmp/gcc_arm64le.tar.gz && \
      for f in /opt/gcc_arm64le/bin/aarch64-linux-gnueabi-*; do \
        ln -sf "$f" "/opt/gcc_arm64le/bin/aarch64-linux-gnu-${f##*/aarch64-linux-gnueabi-}"; \
      done; \
    else \
      for t in gcc g++ cpp as ld ld.bfd ar nm objcopy objdump readelf strip; do \
        if command -v "$t" >/dev/null 2>&1; then \
          ln -sf "$(command -v "$t")" "/opt/gcc_arm64le/bin/aarch64-linux-gnu-$t"; \
        fi; \
      done; \
    fi

RUN for i in 1 2 3; do \
      rm -rf /opt/optee_os; \
      timeout 300 git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 clone --depth 1 --branch ${VERSION} https://github.com/OP-TEE/optee_os /opt/optee_os && break; \
      if [ "$i" -eq 3 ]; then exit 1; fi; \
    done

WORKDIR /opt/optee_os

RUN PATH=/opt/gcc_arm64le/bin:${PATH} make -j"$(nproc)" PLATFORM=vexpress-qemu_armv8a CFG_USER_TA_TARGETS=ta_arm64

FROM ${BASE}
ARG VERSION=4.11.0

RUN dnf install -y \
      git gcc gcc-c++ make \
      findutils gawk dtc \
      python3-pyelftools python3-cryptography \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/gcc_arm64le /opt/gcc_arm64le
COPY --from=builder /opt/optee_os /opt/optee_os

ENV PATH=/opt/gcc_arm64le/bin:${PATH}

WORKDIR /opt/optee_os

USER root

CMD ["bash"]
