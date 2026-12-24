ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=9.8.0

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      curl \
      tbb-devel \
      lapack-devel \
      zlib-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o dealii-${VERSION}.tar.gz \
      https://github.com/dealii/dealii/releases/download/v${VERSION}/dealii-${VERSION}.tar.gz \
    && echo "d8d66aac57baad145a752d3f11cf72cfa9457e3f99ae09e5c8d5c9259a83aee1  dealii-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -xzf dealii-${VERSION}.tar.gz \
    && rm dealii-${VERSION}.tar.gz

RUN cmake -S /opt/dealii-${VERSION} -B /opt/dealii-build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DDEAL_II_WITH_MPI=OFF \
      -DDEAL_II_WITH_TBB=ON \
      -DDEAL_II_WITH_LAPACK=ON \
      -DDEAL_II_WITH_UMFPACK=ON \
      -DDEAL_II_COMPONENT_EXAMPLES=ON \
      -DDEAL_II_ALLOW_PLATFORM_INTROSPECTION=OFF \
    && cmake --build /opt/dealii-build -j$(nproc) \
    && cmake --install /opt/dealii-build \
    && mkdir -p /usr/local/share/licenses/deal.ii \
    && cp /opt/dealii-${VERSION}/LICENSE.md /usr/local/share/licenses/deal.ii/LICENSE.md

FROM ${BASE}

ARG VERSION=9.8.0

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      tbb-devel \
      lapack-devel \
      zlib-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/deal.ii.conf \
    && ldconfig \
    && mkdir -p /usr/local/share/deal.ii \
    && printf '%s\n' "${VERSION}" > /usr/local/share/deal.ii/VERSION

USER root

CMD ["bash"]
