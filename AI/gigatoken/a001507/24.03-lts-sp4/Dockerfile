FROM openeuler/openeuler:24.03-lts-sp4 AS builder

ARG VERSION=a001507
ARG COMMIT=a001507569e22b4354780b1939070ca77419c309
ARG RUST_NIGHTLY=nightly-2026-11-02

ENV RUSTUP_HOME=/usr/local/rustup \
    CARGO_HOME=/usr/local/cargo \
    PATH=/usr/local/cargo/bin:${PATH} \
    RUSTUP_TOOLCHAIN=${RUST_NIGHTLY} \
    CARGO_HTTP_TIMEOUT=600 \
    CARGO_NET_RETRY=5

LABEL author="openEuler CloudNative SIG" description="Gigatoken - language model tokenization at GB/s"

RUN dnf install -y \
      python3-devel python3-pip \
      gcc gcc-c++ make cmake perl patchelf xz \
      git curl && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 -o /tmp/rustup-init "https://static.rust-lang.org/rustup/dist/$(uname -m)-unknown-linux-gnu/rustup-init" && \
    curl -fSL --connect-timeout 30 --retry 3 -o /tmp/rustup-init.sha256 "https://static.rust-lang.org/rustup/dist/$(uname -m)-unknown-linux-gnu/rustup-init.sha256" && \
    (cd /tmp && sha256sum -c rustup-init.sha256) && \
    chmod +x /tmp/rustup-init && \
    /tmp/rustup-init -y --no-modify-path --profile minimal --default-toolchain "${RUST_NIGHTLY}" && \
    rm -f /tmp/rustup-init /tmp/rustup-init.sha256

RUN git init /src/gigatoken && \
    git -C /src/gigatoken remote add origin https://github.com/marcelroed/gigatoken.git && \
    git -C /src/gigatoken fetch --depth 1 origin "${COMMIT}" && \
    git -C /src/gigatoken checkout FETCH_HEAD && \
    test "$(git -C /src/gigatoken rev-parse HEAD)" = "${COMMIT}"

RUN pip3 install --no-cache-dir -i https://pypi.tuna.tsinghua.edu.cn/simple --extra-index-url https://pypi.org/simple maturin==1.14.1 && \
    cd /src/gigatoken && \
    maturin build --release --locked --out /tmp/wheels

FROM openeuler/openeuler:24.03-lts-sp4

ARG VERSION=a001507

LABEL author="openEuler CloudNative SIG" description="Gigatoken - language model tokenization at GB/s" version="${VERSION}"

RUN dnf install -y python3-pip && \
    dnf clean all

COPY --from=builder /tmp/wheels/*.whl /tmp/

RUN pip3 install --no-cache-dir -i https://pypi.tuna.tsinghua.edu.cn/simple --extra-index-url https://pypi.org/simple \
      /tmp/gigatoken-*.whl \
      "numpy==2.4.6" \
      "awkward==2.15.1" \
      "typer==0.29.4" && \
    rm -f /tmp/gigatoken-*.whl && \
    python3 -c 'import gigatoken; tokens = list(gigatoken.pretokenizer(b"Hello, world!")); assert b"".join(tokens) == b"Hello, world!", tokens'

USER root

CMD ["/bin/bash"]
