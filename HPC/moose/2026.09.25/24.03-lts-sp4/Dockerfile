ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2026.09.25
ENV MOOSE_VERSION=${VERSION}

RUN yum install -y \
        gcc gcc-c++ gcc-gfortran make cmake \
        openmpi-devel openblas-devel eigen3-devel libtirpc-devel zlib-devel \
        python3 python3-devel python3-pyyaml python3-packaging python3-jinja2 \
        perl autoconf automake libtool patchelf \
        curl git tar gzip xz which sed grep diffutils coreutils findutils file && \
    yum clean all

COPY build.sh /opt/build.sh
RUN sed -i \
        -e 's#^PETSC_GIT=.*#PETSC_GIT=4146d835194c349a4ba9c55592652e4f630a7743#' \
        -e 's#^SLEPC_VER=.*#SLEPC_VER=3.25.1#' \
        -e 's#^LIBMESH_GIT=.*#LIBMESH_GIT=90766057ef390adc9968b529e8ded2a87b0a77c7#' \
        -e 's#^METAPHYSICL_GIT=.*#METAPHYSICL_GIT=d40fd8a6f83bf8ba3be29b9e38416ec7e29def36#' \
        -e 's#^TIMPI_GIT=.*#TIMPI_GIT=4fc093f216a94332b1869963495ad0cb5e1b2c9c#' \
        -e 's#^AUTOCONF_SUB_GIT=.*#AUTOCONF_SUB_GIT=83f2d766b334b869d14898ab4ed51b49942be40e#' \
        -e 's#^WASP_GIT=.*#WASP_GIT=ce25dcde73ba81c70c330204ea5bf856762b95ac#' \
        -e 's#^TRIBITS_GIT=.*#TRIBITS_GIT=dfe18960c063ea40d85dfe414b9092adb00636da#' \
        -e 's#^TESTFRAMEWORK_GIT=.*#TESTFRAMEWORK_GIT=85f370444a747ca1a6d8b38c060362255f85ca2b#' \
        -e 's#^MOOSE_TAG=.*#MOOSE_TAG=2026-09-25-release#' \
        -e 's#"[0-9]\{4\}\.[0-9]\{2\}\.[0-9]\{2\}"#"2026.09.25"#' \
        -e 's|^# Pinned upstream revisions.*|# Pinned upstream revisions (must match the moose 2026-09-25-release submodules)|' \
        /opt/build.sh && \
    chmod +x /opt/build.sh && /opt/build.sh && rm -f /opt/build.sh

USER root
