ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.3.2
ARG TARGETARCH

RUN dnf install -y \
      git curl tar gzip patch \
      gcc gcc-c++ make cmake \
      python3-pip python3-devel \
    && dnf clean all && rm -rf /var/cache/dnf

RUN if [ "${TARGETARCH}" = "arm64" ] || [ "$(uname -m)" = "aarch64" ]; then \
      curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
        -o /tmp/hmmer.tar.gz http://eddylab.org/software/hmmer/hmmer-3.4.tar.gz \
      && echo "ca70d94fd0cf271bd7063423aabb116d42de533117343a9b27a65c17ff06fbf3  /tmp/hmmer.tar.gz" | sha256sum -c - \
      && tar -xzf /tmp/hmmer.tar.gz -C /tmp \
      && cd /tmp/hmmer-3.4 \
      && ./configure --prefix=/opt/hmmer \
      && make -j"$(nproc)" \
      && make install \
      && rm -rf /tmp/hmmer-3.4 /tmp/hmmer.tar.gz; \
    else \
      curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
        -o /tmp/hmmer.tar.gz http://eddylab.org/software/hmmer/hmmer-3.3.2.tar.gz \
      && echo "92fee9b5efe37a5276352d3502775e7c46e9f7a0ee45a331eacb2a0cac713c69  /tmp/hmmer.tar.gz" | sha256sum -c - \
      && tar -xzf /tmp/hmmer.tar.gz -C /tmp \
      && cd /tmp/hmmer-3.3.2 \
      && ./configure --prefix=/opt/hmmer \
      && make -j"$(nproc)" \
      && make install \
      && rm -rf /tmp/hmmer-3.3.2 /tmp/hmmer.tar.gz; \
    fi

RUN git clone --depth 1 --branch v3.5.1 https://github.com/TimoLassmann/kalign.git /tmp/kalign \
    && cmake -S /tmp/kalign -B /tmp/kalign/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/opt/kalign \
      -DUSE_OPENMP=OFF \
      -DUSE_THREADPOOL=ON \
    && cmake --build /tmp/kalign/build -j"$(nproc)" \
    && cmake --install /tmp/kalign/build \
    && rm -rf /tmp/kalign

RUN git clone --depth 1 --branch v3.3.0 https://github.com/soedinglab/hh-suite.git /tmp/hh-suite \
    && cmake -S /tmp/hh-suite -B /tmp/hh-suite/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/opt/hhsuite \
    && cmake --build /tmp/hh-suite/build -j"$(nproc)" \
    && cmake --install /tmp/hh-suite/build \
    && rm -rf /tmp/hh-suite

RUN git clone --depth 1 --branch v${VERSION} https://github.com/google-deepmind/alphafold.git /app/alphafold \
    && rm -rf /app/alphafold/.git

COPY openmm8.patch /tmp/openmm8.patch
RUN cd /app/alphafold && patch -p1 < /tmp/openmm8.patch && rm -f /tmp/openmm8.patch

RUN pip3 install --no-cache-dir -i https://pypi.tuna.tsinghua.edu.cn/simple --extra-index-url https://pypi.org/simple \
      absl-py==1.0.0 \
      biopython==1.81 \
      chex==0.1.86 \
      dm-haiku==0.0.12 \
      dm-tree==0.1.8 \
      docker==5.0.0 \
      etils==1.7.0 \
      flax==0.8.4 \
      grpcio==1.62.2 \
      h5py==3.12.1 \
      immutabledict==2.0.0 \
      jax==0.4.26 \
      jaxlib==0.4.26 \
      keras==3.3.3 \
      ml-collections==0.1.0 \
      ml-dtypes==0.3.2 \
      msgpack==1.0.8 \
      nest_asyncio==1.6.0 \
      numpy==1.24.3 \
      openmm==8.5.2 \
      optax==0.2.2 \
      orbax-checkpoint==0.5.9 \
      pandas==2.2.2 \
      pdbfixer==1.12.0 \
      protobuf==4.25.3 \
      PyYAML==6.0.1 \
      rich==13.7.1 \
      scipy==1.11.4 \
      setuptools==70.3.0 \
      tensorboard==2.16.2 \
      tensorflow-io-gcs-filesystem==0.37.1 \
      tensorstore==0.1.63 \
      typing-extensions==4.12.2 \
    && if [ "${TARGETARCH}" = "arm64" ] || [ "$(uname -m)" = "aarch64" ]; then \
         pip3 install --no-cache-dir -i https://pypi.tuna.tsinghua.edu.cn/simple --extra-index-url https://pypi.org/simple tensorflow==2.16.1; \
       else \
         pip3 install --no-cache-dir -i https://pypi.tuna.tsinghua.edu.cn/simple --extra-index-url https://pypi.org/simple tensorflow-cpu==2.16.1; \
       fi

FROM ${BASE}

ARG VERSION=2.3.2

ENV LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    HHLIB=/opt/hhsuite \
    PATH=/opt/hhsuite/bin:/opt/hmmer/bin:/opt/kalign/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

RUN dnf install -y \
      libgomp ocl-icd \
    && dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /usr/local /usr/local
COPY --from=builder /opt/hhsuite /opt/hhsuite
COPY --from=builder /opt/hmmer /opt/hmmer
COPY --from=builder /opt/kalign /opt/kalign
COPY --from=builder /app/alphafold /app/alphafold
COPY stereo_chemical_props.txt /app/alphafold/alphafold/common/stereo_chemical_props.txt

RUN printf '#!/bin/bash\nldconfig\npython3 /app/alphafold/run_alphafold.py "$@"\n' > /app/run_alphafold.sh \
    && chmod +x /app/run_alphafold.sh

WORKDIR /app/alphafold
USER root
ENTRYPOINT ["/app/run_alphafold.sh"]
