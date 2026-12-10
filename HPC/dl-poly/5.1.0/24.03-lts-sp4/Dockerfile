ARG BASE=openeuler/openeuler:24.03-lts-sp4
ARG VERSION=5.1.0
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=5.1.0
ARG DLPOLY_SHA256=6a916dfb854a859b1efa415d2f216a723748fdf0c5af4ecb0c14121fbd34cb16

RUN dnf install -y --disablerepo=source gcc-gfortran cmake make wget openmpi-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf

ENV PATH="/usr/lib64/openmpi/bin:${PATH}"

WORKDIR /opt

RUN wget https://github.com/ccp5UK/dl-poly/archive/refs/tags/${VERSION}.tar.gz \
    && echo "${DLPOLY_SHA256}  ${VERSION}.tar.gz" | sha256sum -c - \
    && tar -xzf ${VERSION}.tar.gz \
    && rm -f ${VERSION}.tar.gz

WORKDIR /opt/dl-poly-${VERSION}

RUN mkdir -p build \
    && cd build \
    && cmake .. -DCMAKE_BUILD_TYPE=Release -DWITH_MPI=ON \
    && make -j$(nproc)

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=5.1.0

RUN dnf install -y --disablerepo=source openmpi libgfortran \
    && dnf clean all \
    && rm -rf /var/cache/dnf

ENV PATH="/usr/lib64/openmpi/bin:${PATH}"
ENV OMPI_ALLOW_RUN_AS_ROOT=1
ENV OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1

COPY --from=builder /opt/dl-poly-${VERSION}/build/bin/DLPOLY.Z /opt/dl-poly/bin/DLPOLY.Z

WORKDIR /opt/dl-poly

CMD ["bash"]
