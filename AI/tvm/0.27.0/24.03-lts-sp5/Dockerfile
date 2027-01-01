ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM $BASE

ARG VERSION=0.27.0

RUN yum install -y \
        git cmake make gcc-c++ \
        libxml2-devel llvm-devel zlib-devel \
        python3-devel python3-pip && \
    yum clean all && rm -rf /var/cache/yum

RUN git clone --recursive -b v${VERSION} https://github.com/apache/tvm.git /tvm && \
    sed -i 's/"-isystem"/"-I"/' /tvm/cmake/modules/LLVM.cmake && \
    grep -q 'TVM_LLVM_INCLUDE_FLAGS "-I"' /tvm/cmake/modules/LLVM.cmake

WORKDIR /tvm/build
RUN cp /tvm/cmake/config.cmake . && \
    echo 'set(CMAKE_BUILD_TYPE Release)' >> config.cmake && \
    echo 'set(USE_LLVM ON)' >> config.cmake && \
    echo 'set(HIDE_PRIVATE_SYMBOLS ON)' >> config.cmake && \
    cmake .. && \
    cmake --build . --parallel $(nproc)

RUN cd /tvm/3rdparty/tvm-ffi && \
    pip install --no-cache-dir --timeout 180 --retries 10 -i https://mirrors.aliyun.com/pypi/simple/ . && \
    pip install --no-cache-dir --timeout 180 --retries 10 -i https://mirrors.aliyun.com/pypi/simple/ \
        cloudpickle ml_dtypes numpy packaging psutil pytest scipy tornado typing_extensions xgboost

ENV TVM_LIBRARY_PATH=/tvm/build
ENV PYTHONPATH=/tvm/python:$PYTHONPATH

WORKDIR /workspace
CMD ["/bin/bash"]
