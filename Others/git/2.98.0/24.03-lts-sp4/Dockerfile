ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=2.98.0
WORKDIR /usr/src
RUN dnf install -y \
      gcc gcc-c++ make rust cargo \
      zlib-devel libcurl-devel expat-devel openssl-devel pcre2-devel \
      perl gettext \
      curl tar diffutils \
    && dnf clean all \
    && rm -rf /var/cache/dnf
RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 900 \
      -o git-${VERSION}.tar.gz \
      https://github.com/git/git/archive/refs/tags/v${VERSION}.tar.gz \
    && mkdir git-src \
    && tar -zxf git-${VERSION}.tar.gz --strip-components=1 -C git-src \
    && rm -f git-${VERSION}.tar.gz \
    && cd git-src \
    && make prefix=/usr/local NO_TCLTK=YesPlease -j$(nproc) all \
    && make prefix=/usr/local NO_TCLTK=YesPlease install

FROM ${BASE}
RUN dnf install -y \
      zlib libcurl expat openssl-libs pcre2 \
      perl \
    && dnf clean all \
    && rm -rf /var/cache/dnf
COPY --from=builder /usr/local /usr/local
ENV PATH=/usr/local/bin:$PATH
USER root
CMD ["bash"]
