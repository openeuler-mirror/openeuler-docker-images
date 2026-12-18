ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.0

RUN yum install -y \
        make \
        gcc \
        gcc-c++ \
        cmake \
        git \
        wget \
        boost \
        gflags-devel \
        glog-devel \
        hdf5-devel \
        leveldb-devel \
        lmdb-devel \
        protobuf-devel \
        protobuf-compiler \
        snappy-devel \
        python3-pandas \
        boost-devel \
        python3-devel \
        python3-pip \
        python3-numpy \
        python3-scipy \
        python3-protobuf \
        python3-pyyaml \
        opencv \
        openblas-devel \
        patch \
        doxygen \
        ghostscript && \
    yum clean all

ENV CAFFE_ROOT=/opt/caffe
WORKDIR $CAFFE_ROOT

RUN git clone -b ${VERSION} --depth 1 https://github.com/BVLC/caffe.git . && \
    python3 -m pip install --no-cache-dir \
        scikit-image==0.22.0 \
        six==1.16.0 \
        pydot==1.4.2 && \
    ln -sf /usr/bin/python3 /usr/bin/python && \
    BOOST_PY="$(find /usr/lib64 /usr/lib -maxdepth 1 -name 'libboost_python3*.so*' 2>/dev/null | head -n 1)" && \
    test -n "${BOOST_PY}" && \
    ln -sf "${BOOST_PY}" "$(dirname "${BOOST_PY}")/libboost_python.so"

COPY opencv.patch $CAFFE_ROOT/
COPY protobuf.patch $CAFFE_ROOT/
COPY Makefile.patch $CAFFE_ROOT/
RUN cd $CAFFE_ROOT && \
    patch -Np1 < Makefile.patch && \
    patch -Np1 < opencv.patch && \
    patch -Np1 < protobuf.patch && \
    mkdir build && cd build && \
    cmake -DCPU_ONLY=1 -Dpython_version=3 -DPYTHON_EXECUTABLE=/usr/bin/python3 .. && \
    make -j"$(nproc)"

ENV PYCAFFE_ROOT=${CAFFE_ROOT}/python
ENV PYTHONPATH=${PYCAFFE_ROOT}${PYTHONPATH:+:${PYTHONPATH}}
ENV PATH=${CAFFE_ROOT}/build/tools:${PYCAFFE_ROOT}:${PATH}
RUN echo "$CAFFE_ROOT/build/lib" >> /etc/ld.so.conf.d/caffe.conf && ldconfig

WORKDIR /workspace
