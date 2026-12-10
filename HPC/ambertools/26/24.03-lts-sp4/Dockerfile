ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=26

RUN dnf update -y \
    && dnf install -y tcsh make cmake gcc gcc-gfortran gcc-c++ which flex bison patch bc libXt-devel libXext-devel perl util-linux wget curl ca-certificates bzip2 bzip2-devel zlib-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

COPY UseMiniconda.cmake .

RUN curl -fsSL --connect-timeout 30 --retry 3 --retry-delay 5 \
        -F "Name=openEuler" -F "Institution=openEuler" \
        https://ambermd.org/cgi-bin/AmberTools${VERSION}-get.pl \
        -o ambertools${VERSION}.tar.bz2 \
    && echo "370620f5ddb646e552a182ce8625b78e  ambertools${VERSION}.tar.bz2" | md5sum -c -

RUN tar xf ambertools${VERSION}.tar.bz2 \
    && cd ambertools${VERSION}_src \
    && mv -f /opt/UseMiniconda.cmake ./cmake/UseMiniconda.cmake \
    && printf '%s\n' \
        'if(NOT APPLE AND CMAKE_SYSTEM_PROCESSOR STREQUAL "aarch64")' \
        '    target_compile_options(resp PRIVATE -mcmodel=large)' \
        '    set_target_properties(resp PROPERTIES LINK_FLAGS "-mcmodel=large")' \
        'endif()' >> AmberTools/src/etc/CMakeLists.txt \
    && cd build \
    && ./run_cmake \
    && make install

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=26

COPY --from=builder /opt/ambertools${VERSION} /opt/ambertools${VERSION}

ENV AMBERHOME=/opt/ambertools${VERSION}
ENV PATH=$AMBERHOME/bin:$PATH
ENV LD_LIBRARY_PATH=$AMBERHOME/lib
ENV PYTHONPATH=$AMBERHOME/lib/python3.10/site-packages
ENV QUICK_BASIS=$AMBERHOME/AmberTools/src/quick/basis

CMD ["tleap"]
