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
    wget -q https://www.python.org/ftp/python/2.7.18/Python-2.7.18.tgz \
      -O /tmp/Python-2.7.18.tgz; \
    cd /tmp; \
    tar xzf Python-2.7.18.tgz; \
    cd Python-2.7.18; \
    ./configure --prefix=/opt/python27 --enable-unicode=ucs4; \
    make -j "$(nproc)"; \
    make install; \
    rm -rf /tmp/Python-2.7.18*

RUN set -eux; \
    wget -q https://bootstrap.pypa.io/pip/2.7/get-pip.py \
      -O /tmp/get-pip.py; \
    /opt/python27/bin/python2.7 /tmp/get-pip.py; \
    rm /tmp/get-pip.py; \
    ln -sf /opt/python27/bin/python2.7 /usr/local/bin/python2; \
    ln -sf /opt/python27/bin/python2.7 /usr/local/bin/python; \
    [ "$(python2 --version 2>&1)" = "Python 2.7.18" ]; \
    python2 -c 'import ssl; print(ssl.OPENSSL_VERSION)'; \
    dnf clean all

RUN set -eux; \
    /usr/local/bin/python2 -m pip install --no-cache-dir --upgrade "pip==20.3.4"; \
    /usr/local/bin/python2 -m pip --version; \
    dnf clean all

RUN /usr/local/bin/python2 -m pip install --no-cache-dir "numpy==1.16.6"

WORKDIR /workspace
RUN git clone https://github.com/ralic/Code_Aster.git && \
    cd Code_Aster && \
    git checkout ${VERSION}

COPY aarch64.patch /tmp/aarch64.patch

RUN set -eux; \
    cd Code_Aster; \
    git apply /tmp/aarch64.patch; \
    ./waf configure -p --prefix=/usr/local --disable-metis; \
    ./waf build -p; \
    ./waf install -p; \
    test -x /usr/local/bin/aster; \
    PKGINFO="$(ls /usr/local/lib*/aster/aster_pkginfo.py 2>/dev/null | head -n1)"; \
    test -n "${PKGINFO}"; \
    PKGDIR="$(dirname "${PKGINFO}")"; \
    python2 -c "import sys; sys.path.insert(0, '${PKGDIR}'); import aster_pkginfo; print(aster_pkginfo.version_info)"; \
    /usr/local/bin/aster -c "import aster; print(aster.__name__)"

WORKDIR /workspace/Code_Aster
