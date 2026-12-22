ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=220d04e

ENV GIT_CONFIG_COUNT=3 \
    GIT_CONFIG_KEY_0=http.version \
    GIT_CONFIG_VALUE_0=HTTP/1.1 \
    GIT_CONFIG_KEY_1=http.lowSpeedLimit \
    GIT_CONFIG_VALUE_1=1000 \
    GIT_CONFIG_KEY_2=http.lowSpeedTime \
    GIT_CONFIG_VALUE_2=60

RUN dnf install -y \
      git \
      python3-pip python3-devel \
      gcc gcc-c++ make && \
    dnf clean all

RUN for attempt in 1 2 3; do \
        git clone https://github.com/meta-llama/PurpleLlama.git /opt/PurpleLlama && break; \
        rm -rf /opt/PurpleLlama; \
    done && \
    cd /opt/PurpleLlama && \
    git checkout ${VERSION}

RUN python3 -m venv /opt/venv

ENV PATH=/opt/venv/bin:$PATH \
    PIP_INDEX_URL=https://pypi.tuna.tsinghua.edu.cn/simple \
    PIP_EXTRA_INDEX_URL=https://repo.huaweicloud.com/repository/pypi/simple \
    PIP_DEFAULT_TIMEOUT=60 \
    PIP_RETRIES=3

RUN python3 -m pip install --no-cache-dir \
      --index-url https://download.pytorch.org/whl/cpu \
      --extra-index-url https://pypi.tuna.tsinghua.edu.cn/simple \
      torch==2.7.0+cpu

RUN python3 -m pip install --no-cache-dir \
      semgrep==1.100.0 \
      pyyaml==6.0.1 \
      huggingface_hub==0.30.2 \
      transformers==4.51.3 \
      pydantic==2.11.3 \
      openai==1.76.0 \
      typer==0.15.2 \
      numpy==2.1.1

RUN python3 -m pip install --no-cache-dir \
      paramiko==3.4.0 \
      pillow==12.2.0 \
      sacrebleu==2.0.0 \
      tqdm==4.66.3 \
      typing-extensions==4.11.0 \
      langchain-core==1.2.28 \
      tree-sitter==0.24.0 \
      tree-sitter-cpp==0.23.4 \
      async_lru==2.0.5 \
      boto3==1.37.31 \
      pypdf==6.10.2 \
      pdf2image==1.17.0 \
      setuptools==78.1.1 \
      llama-stack-client==0.2.2 \
      tika==3.1.0 \
      google-api-python-client==2.168.0 \
      peewee==3.17.9 \
      pandas==2.2.3

RUN python3 -m pip install --no-cache-dir --no-deps \
      /opt/PurpleLlama/CodeShield \
      /opt/PurpleLlama/LlamaFirewall \
      /opt/PurpleLlama/SensitiveDocClassification && \
    python3 -m pip cache purge

FROM ${BASE}

RUN dnf install -y \
      java-17-openjdk-headless \
      tesseract tesseract-langpack-eng tesseract-langpack-fra && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 \
      -o /tmp/tika-server.jar \
      https://repo1.maven.org/maven2/org/apache/tika/tika-server-standard/3.1.0/tika-server-standard-3.1.0.jar && \
    curl -fSL --connect-timeout 30 --retry 3 \
      -o /tmp/tika-server.jar.md5 \
      https://repo1.maven.org/maven2/org/apache/tika/tika-server-standard/3.1.0/tika-server-standard-3.1.0.jar.md5 && \
    echo "$(cat /tmp/tika-server.jar.md5)  /tmp/tika-server.jar" | md5sum -c -

ENV PATH=/opt/venv/bin:$PATH \
    PYTHONPATH=/opt/PurpleLlama \
    HF_HOME=/root/.cache/huggingface \
    TIKA_SERVER_JAR=/tmp/tika-server.jar

COPY --from=builder /opt/venv /opt/venv
COPY --from=builder /opt/PurpleLlama /opt/PurpleLlama

WORKDIR /opt/PurpleLlama

CMD ["/bin/bash"]
