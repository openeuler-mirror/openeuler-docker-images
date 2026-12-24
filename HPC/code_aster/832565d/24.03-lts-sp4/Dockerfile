ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=832565d

RUN dnf install -y \
      git gcc gcc-c++ gcc-gfortran make cmake wget \
      lapack-devel blas-devel openblas-devel \
      openssl-devel bzip2-devel zlib-devel && \
    dnf clean all

RUN set -eux; \
    (dnf list --available python2 python2-devel 2>&1 || true) \
      > /var/log/code_aster-python2-dnf-query.log; \
    if dnf install -y python2 python2-devel \
        && python2 --version 2>&1 | grep -qx 'Python 2.7.18'; then \
        echo "using dnf-provided Python 2.7.18" >> /var/log/code_aster-python2-dnf-query.log; \
        ln -sf "$(command -v python2)" /usr/local/bin/python2; \
        ln -sf "$(command -v python2)" /usr/local/bin/python; \
    else \
        echo "dnf repository lacks usable Python 2.7.18; building from source" >> /var/log/code_aster-python2-dnf-query.log; \
        wget -q https://www.python.org/ftp/python/2.7.18/Python-2.7.18.tgz \
          -O /tmp/Python-2.7.18.tgz; \
        echo "da3080e3b488f648a3d7a4560ddee895284c3380b11d6de75edb986526b9a814  /tmp/Python-2.7.18.tgz" | sha256sum -c -; \
        cd /tmp; \
        tar xzf Python-2.7.18.tgz; \
        cd Python-2.7.18; \
        ./configure --prefix=/opt/python27 --enable-unicode=ucs4; \
        make -j "$(nproc)"; \
        make install; \
        cd /; \
        rm -rf /tmp/Python-2.7.18*; \
        ln -sf /opt/python27/bin/python2.7 /usr/local/bin/python2; \
        ln -sf /opt/python27/bin/python2.7 /usr/local/bin/python; \
    fi; \
    python2 -c 'import ssl; print(ssl.OPENSSL_VERSION)'; \
    dnf clean all

RUN wget -q https://bootstrap.pypa.io/pip/2.7/get-pip.py \
      -O /tmp/get-pip.py && \
    echo "40ee07eac6674b8d60fce2bbabc148cf0e2f1408c167683f110fd608b8d6f416  /tmp/get-pip.py" | sha256sum -c - && \
    /usr/local/bin/python2 /tmp/get-pip.py && \
    rm /tmp/get-pip.py

RUN /usr/local/bin/python2 -m pip install --no-cache-dir "numpy==1.16.6"

WORKDIR /workspace
RUN git clone https://github.com/ralic/Code_Aster.git && \
    cd Code_Aster && \
    git checkout ${VERSION}

COPY aarch64.patch /tmp/aarch64.patch

RUN cd Code_Aster && \
    git apply /tmp/aarch64.patch && \
    ./waf configure -p --prefix=/usr/local --disable-metis && \
    ./waf build -p && \
    ./waf install -p && \
    test -x /usr/local/bin/aster && \
    /usr/local/bin/aster --version

WORKDIR /workspace/Code_Aster
