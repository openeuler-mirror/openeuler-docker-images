ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=0.10.0
ARG TOOLCHAIN_VERSION=13.3.rel1

RUN dnf install -y \
      gcc gcc-c++ make cmake git perl \
      python3 python3-pyelftools xz \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN set -eux; \
    case "$(uname -m)" in \
      x86_64|amd64) TC_ARCH=x86_64; TC_SHA256=7fedf894040580b1db747d06ac5d4263c46e591ffe7695656d1da5accb00a159 ;; \
      aarch64|arm64) TC_ARCH=aarch64; TC_SHA256=fad7d567be5c095943d42f7078ea6f9a8452062dfe151152c2ec825814d254e0 ;; \
      *) echo "Unsupported architecture: $(uname -m)"; exit 1 ;; \
    esac; \
    curl -fSL --connect-timeout 30 --retry 3 -o /tmp/arm-gnu-toolchain.tar.xz \
      "https://developer.arm.com/-/media/Files/downloads/gnu/${TOOLCHAIN_VERSION}/binrel/arm-gnu-toolchain-${TOOLCHAIN_VERSION}-${TC_ARCH}-aarch64-none-elf.tar.xz"; \
    echo "${TC_SHA256}  /tmp/arm-gnu-toolchain.tar.xz" | sha256sum -c -; \
    mkdir -p /opt/arm-gnu-toolchain; \
    tar -xJf /tmp/arm-gnu-toolchain.tar.xz -C /opt/arm-gnu-toolchain --strip-components=1; \
    rm -f /tmp/arm-gnu-toolchain.tar.xz

ENV PATH=/opt/arm-gnu-toolchain/bin:$PATH
ENV CROSS_COMPILE=aarch64-none-elf-

RUN for attempt in 1 2 3; do \
      timeout 300 git clone --branch tf-rmm-v${VERSION} --depth 1 https://github.com/TF-RMM/tf-rmm.git /opt/tf-rmm && break; \
      rm -rf /opt/tf-rmm; \
      test "${attempt}" -lt 3 || exit 1; \
      sleep 5; \
    done

WORKDIR /opt/tf-rmm

RUN cmake -DRMM_CONFIG=fvp_defcfg -S /opt/tf-rmm -B /opt/tf-rmm/build && \
    cmake --build /opt/tf-rmm/build -j"$(nproc)"

FROM ${BASE}

RUN dnf install -y \
      gcc gcc-c++ make cmake git perl \
      python3 python3-pyelftools \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/arm-gnu-toolchain /opt/arm-gnu-toolchain
COPY --from=builder /opt/tf-rmm /opt/tf-rmm

ENV PATH=/opt/arm-gnu-toolchain/bin:$PATH
ENV CROSS_COMPILE=aarch64-none-elf-

WORKDIR /opt/tf-rmm

CMD ["bash"]
