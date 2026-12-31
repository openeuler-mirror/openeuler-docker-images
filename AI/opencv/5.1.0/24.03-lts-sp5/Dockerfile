FROM openeuler/openeuler:24.03-lts-sp5 AS builder
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ENV GIT_CONFIG_COUNT=2 \
    GIT_CONFIG_KEY_0=http.version \
    GIT_CONFIG_VALUE_0=HTTP/1.1 \
    GIT_CONFIG_KEY_1=http.postBuffer \
    GIT_CONFIG_VALUE_1=524288000
ARG VERSION=5.1.0
RUN dnf install -y \
      git gcc gcc-c++ make cmake pkgconf \
      python3 python3-devel python3-numpy \
      libjpeg-turbo-devel libpng-devel libtiff-devel && \
    dnf clean all
RUN git clone --depth 1 --branch ${VERSION} https://github.com/opencv/opencv.git /tmp/opencv
RUN cmake -S /tmp/opencv -B /tmp/opencv/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBUILD_opencv_world=OFF \
      -DBUILD_EXAMPLES=OFF \
      -DBUILD_TESTS=OFF \
      -DBUILD_PERF_TESTS=OFF \
      -DBUILD_LIST=core,imgproc,imgcodecs,videoio,dnn,python3 \
      -DBUILD_opencv_python3=ON \
      -DOPENCV_ENABLE_NONFREE=OFF && \
    cmake --build /tmp/opencv/build --target install --parallel $(nproc) && \
    rm -rf /tmp/opencv

FROM openeuler/openeuler:24.03-lts-sp5
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
LABEL author="openEuler CloudNative SIG" description="OpenCV built from source on openEuler 24.03-LTS-SP5"
RUN dnf install -y \
      python3 python3-numpy \
      libjpeg-turbo libpng libtiff && \
    dnf clean all
COPY --from=builder /usr/local /usr/local
RUN echo "/usr/local/lib64" > /etc/ld.so.conf.d/opencv.conf && \
    ldconfig && \
    /usr/local/bin/opencv_version && \
    python3 -c "import cv2; print('cv2', cv2.__version__)"
CMD ["/bin/bash"]
