ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=5.5.6

WORKDIR /usr/src/tesseract

RUN dnf install -y \
      gcc gcc-c++ make cmake pkgconf \
      leptonica-devel libicu-devel \
      libarchive-devel libcurl-devel \
      libtiff-devel libpng-devel libjpeg-turbo-devel libwebp-devel \
      giflib-devel openjpeg2-devel zlib-devel \
      pango-devel cairo-devel fontconfig-devel \
      tesseract-langpack-eng \
    && dnf clean all

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o tesseract.tar.gz \
      "https://github.com/tesseract-ocr/tesseract/archive/refs/tags/${VERSION}.tar.gz" && \
    tar -xzf tesseract.tar.gz --strip-components=1 && \
    rm -f tesseract.tar.gz && \
    cmake -S . -B build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/opt/tesseract && \
    cmake --build build -j"$(nproc)" && \
    cmake --install build && \
    cp /usr/share/tesseract/tessdata/eng.traineddata /opt/tesseract/share/tessdata/

FROM ${BASE}

RUN dnf install -y \
      leptonica libicu libarchive libcurl \
      pango cairo fontconfig \
    && dnf clean all

COPY --from=builder /opt/tesseract/ /usr/local/

ENV TESSDATA_PREFIX=/usr/local/share/tessdata

USER root

CMD ["tesseract", "--version"]
