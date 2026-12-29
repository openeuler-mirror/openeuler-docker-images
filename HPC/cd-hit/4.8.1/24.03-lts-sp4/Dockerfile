ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE AS builder
ARG VERSION=4.8.1
RUN dnf install -y \
      gcc gcc-c++ make \
      zlib-devel \
      curl tar && \
    dnf clean all
RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 \
      -o /tmp/cd-hit.tar.gz \
      https://github.com/weizhongli/cdhit/releases/download/V${VERSION}/cd-hit-v${VERSION}-2019-0228.tar.gz && \
    tar -xzf /tmp/cd-hit.tar.gz -C /tmp && \
    cd /tmp/cd-hit-v${VERSION}-2019-0228 && \
    make -j$(nproc) && \
    make -C cd-hit-auxtools -j$(nproc) && \
    mkdir -p /opt/cd-hit/bin && \
    make install PREFIX=/opt/cd-hit/bin && \
    install -m 0755 cd-hit-auxtools/cd-hit-dup cd-hit-auxtools/cd-hit-lap cd-hit-auxtools/read-linker /opt/cd-hit/bin/ && \
    rm -rf /tmp/cd-hit.tar.gz /tmp/cd-hit-v${VERSION}-2019-0228
FROM $BASE
ARG VERSION=4.8.1
RUN dnf install -y \
      zlib libgomp libstdc++ \
      perl && \
    dnf clean all
COPY --from=builder /opt/cd-hit/bin/ /usr/local/bin/
USER root
WORKDIR /workspace
CMD ["/bin/bash"]
