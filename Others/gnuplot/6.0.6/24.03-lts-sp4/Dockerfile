ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=6.0.6

RUN dnf install -y \
      gcc gcc-c++ make pkgconf \
      readline-devel \
      gd-devel libpng-devel libjpeg-turbo-devel \
      cairo-devel pango-devel \
      lua-devel lua \
      libX11-devel libXaw-devel libXpm-devel libXext-devel libXrender-devel libXt-devel \
      libwebp-devel \
      curl tar gzip && \
    dnf clean all

WORKDIR /usr/src/gnuplot

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o gnuplot-${VERSION}.tar.gz \
      https://downloads.sourceforge.net/project/gnuplot/gnuplot/${VERSION}/gnuplot-${VERSION}.tar.gz && \
    echo "9d39d8499c9533550144092375aac45ba8bf0c18c9cee50897fe411b6d93004e  gnuplot-${VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf gnuplot-${VERSION}.tar.gz && \
    cd gnuplot-${VERSION} && \
    ./configure --prefix=/usr/local && \
    make -j"$(nproc)" && \
    make install DESTDIR=/staging

FROM ${BASE}

ARG VERSION=6.0.6

RUN dnf install -y \
      readline \
      gd libpng libjpeg-turbo \
      cairo pango \
      lua \
      libX11 libXaw libXpm libXext libXrender libXt \
      libwebp && \
    dnf clean all

COPY --from=builder /staging/usr/local /usr/local

ENV PATH=/usr/local/bin:$PATH

WORKDIR /workspace
USER root
CMD ["gnuplot"]
