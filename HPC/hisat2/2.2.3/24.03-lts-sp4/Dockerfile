ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.2.3

RUN dnf install -y \
      gcc gcc-c++ make \
      curl tar gzip && \
    dnf clean all

WORKDIR /tmp/hisat2
RUN curl -fSL --connect-timeout 30 --retry 3 \
      -o hisat2.tar.gz \
      https://github.com/DaehwanKimLab/hisat2/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -xzf hisat2.tar.gz --strip-components=1 && \
    rm -f hisat2.tar.gz && \
    case "$(uname -m)" in \
      aarch64|arm64) make -j "$(nproc)" EXTRA_FLAGS="-std=c++11 -fsigned-char" ;; \
      *) make -j "$(nproc)" ;; \
    esac

FROM ${BASE}

ARG VERSION=2.2.3

RUN dnf install -y \
      perl && \
    dnf clean all && \
    ln -s /usr/bin/python3 /usr/bin/python

COPY --from=builder /tmp/hisat2/hisat2-align-s \
     /tmp/hisat2/hisat2-align-l \
     /tmp/hisat2/hisat2-build-s \
     /tmp/hisat2/hisat2-build-l \
     /tmp/hisat2/hisat2-inspect-s \
     /tmp/hisat2/hisat2-inspect-l \
     /tmp/hisat2/hisat2-repeat \
     /tmp/hisat2/hisat2 \
     /tmp/hisat2/hisat2-build \
     /tmp/hisat2/hisat2-inspect \
     /opt/hisat2/

COPY --from=builder /tmp/hisat2/*.py /opt/hisat2/
COPY --from=builder /tmp/hisat2/LICENSE /opt/hisat2/

RUN chmod +x /opt/hisat2/hisat2 \
      /opt/hisat2/hisat2-build \
      /opt/hisat2/hisat2-inspect \
      /opt/hisat2/hisat2-align-s \
      /opt/hisat2/hisat2-align-l \
      /opt/hisat2/hisat2-build-s \
      /opt/hisat2/hisat2-build-l \
      /opt/hisat2/hisat2-inspect-s \
      /opt/hisat2/hisat2-inspect-l \
      /opt/hisat2/hisat2-repeat \
      /opt/hisat2/*.py

ENV PATH=/opt/hisat2:$PATH
WORKDIR /workspace
USER root
CMD ["/bin/bash"]
