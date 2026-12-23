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
    (dnf list --available python2 python2-devel 2>&1 || true) \
      > /var/log/code_aster-python2-dnf-query.log && \
    dnf clean all

RUN wget -q https://www.python.org/ftp/python/2.7.18/Python-2.7.18.tgz \
      -O /tmp/Python-2.7.18.tgz && \
    cd /tmp && tar xzf Python-2.7.18.tgz && \
    cd Python-2.7.18 && \
    ./configure --prefix=/opt/python27 --enable-unicode=ucs4 && \
    make -j $(nproc) && make install && \
    rm -rf /tmp/Python-2.7.18*

RUN wget -q https://bootstrap.pypa.io/pip/2.7/get-pip.py \
      -O /tmp/get-pip.py && \
    /opt/python27/bin/python2.7 /tmp/get-pip.py && \
    rm /tmp/get-pip.py

RUN /opt/python27/bin/python2.7 -m pip install numpy

WORKDIR /workspace
RUN git clone https://github.com/ralic/Code_Aster.git && \
    cd Code_Aster && \
    git checkout ${VERSION}

RUN ln -sf /opt/python27/bin/python2.7 /usr/local/bin/python2 && \
    ln -sf /opt/python27/bin/python2.7 /usr/local/bin/python && \
    cd Code_Aster && \
    REV=$(git rev-parse --short=7 HEAD) && \
    DATE=$(git show -s --format=%cd --date=format:%d/%m/%Y HEAD) && \
    printf "pkginfo = ((13, 0, 0), '%s', 'default', '%s', 'default', 0, [])\n" "$REV" "$DATE" > bibpyt/pkginfo.py && \
    sed -i "/^int ReadGraphL(graph_t \*, int \*, int \*, int \*, int \*, int \*);/i #ifdef _HAVE_METIS" bibc/renum/onmetl.c && \
    sed -i "/idx_t \*, int \*, idx_t \*, idx_t \*, int \*, int \*, double \*);/a #endif" bibc/renum/onmetl.c && \
    ./waf configure -p --prefix=/usr/local --disable-metis && \
    ./waf build -p && \
    { ./waf install -p || { test -x /usr/local/bin/aster && /usr/local/bin/aster --version; }; }

WORKDIR /workspace/Code_Aster
