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
    LOG=/var/log/code_aster-python2-dnf-query.log; \
    DNF_QUERY="$(dnf list --available python2 python2-devel 2>&1 || true)"; \
    printf '%s\n' "${DNF_QUERY}" > "${LOG}"; \
    USE_DNF=0; \
    if printf '%s\n' "${DNF_QUERY}" | grep -Eq '^python2\.(x86_64|aarch64|noarch)' && \
       printf '%s\n' "${DNF_QUERY}" | grep -Eq '^python2-devel\.(x86_64|aarch64|noarch)'; then \
        echo "dnf repository provides python2/python2-devel; installing via dnf" >> "${LOG}"; \
        dnf install -y python2 python2-devel; \
        DNF_PY2="$(command -v python2)"; \
        DNF_VER="$("${DNF_PY2}" --version 2>&1)"; \
        echo "using dnf-provided Python 2: ${DNF_VER}" >> "${LOG}"; \
        if [ "${DNF_VER}" = "Python 2.7.18" ]; then \
            USE_DNF=1; \
            ln -sf "${DNF_PY2}" /usr/local/bin/python2; \
            ln -sf "${DNF_PY2}" /usr/local/bin/python; \
        else \
            echo "dnf python2 version ${DNF_VER} does not satisfy Python 2.7.18; building from source" >> "${LOG}"; \
            dnf remove -y python2 python2-devel || true; \
        fi; \
    else \
        echo "dnf repository lacks python2/python2-devel; building Python 2.7.18 from source" >> "${LOG}"; \
    fi; \
    if [ "${USE_DNF}" -eq 0 ]; then \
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
    [ "$(python2 --version 2>&1)" = "Python 2.7.18" ]; \
    python2 -c 'import ssl; print(ssl.OPENSSL_VERSION)'; \
    dnf clean all

RUN set -eux; \
    if ! /usr/local/bin/python2 -m pip --version >/dev/null 2>&1; then \
        /usr/local/bin/python2 -m ensurepip >/dev/null 2>&1 \
          || dnf install -y python2-pip; \
    fi; \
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
    /usr/local/bin/aster -c "import aster; print(aster.__file__)"

WORKDIR /workspace/Code_Aster
