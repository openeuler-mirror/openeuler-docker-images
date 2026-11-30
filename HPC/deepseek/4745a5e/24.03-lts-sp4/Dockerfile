ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=4745a5e

ENV LANG=C.UTF-8 \
    DEEPSEEK_HOME=/opt/DeepSeek-LLM \
    PATH=/opt/DeepSeek-LLM:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin 

RUN dnf -y install --nodocs --setopt=install_weak_deps=False \
        git wget curl python3 python3-pip gcc gcc-c++ make && \
    dnf clean all && rm -rf /var/cache/dnf

RUN pip3 install --no-cache-dir \
    "torch==2.4.1" \
    "transformers<5.0" \
    accelerate

WORKDIR /opt

RUN git clone https://github.com/deepseek-ai/DeepSeek-LLM.git ${DEEPSEEK_HOME} && \
    cd ${DEEPSEEK_HOME} && \
    git checkout 4745a5e5d5a803ee51996aaadd5564ee11a2c28a

WORKDIR ${DEEPSEEK_HOME}

RUN sed -i '/^attrdict$/d' requirements.txt && \
    pip3 install --no-cache-dir -r requirements.txt

LABEL org.opencontainers.image.title="deepseek" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.description="DeepSeek-LLM training and inference environment"
