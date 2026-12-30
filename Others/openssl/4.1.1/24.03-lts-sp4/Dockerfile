ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=4.1.1

RUN dnf install -y \
      gcc make \
      perl \
      curl tar gzip \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /usr/src

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o openssl-${VERSION}.tar.gz \
      https://github.com/openssl/openssl/releases/download/openssl-${VERSION}/openssl-${VERSION}.tar.gz \
    && echo "cb6a1080edd2f71fd0cf785d57df479fe67998aa166151f407cb50e50db8fc62 *openssl-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf openssl-${VERSION}.tar.gz \
    && rm -f openssl-${VERSION}.tar.gz

WORKDIR /usr/src/openssl-${VERSION}

RUN ./Configure --prefix=/usr/local --openssldir=/usr/local/ssl shared '-Wl,-rpath,$(LIBRPATH)' \
    && make -j$(nproc) \
    && make install_sw install_ssldirs

FROM ${BASE}

ARG VERSION=4.1.1

COPY --from=builder /usr/local/ /usr/local/
COPY --from=builder /usr/src/openssl-${VERSION}/LICENSE.txt /usr/local/share/licenses/openssl/LICENSE.txt

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/openssl.conf \
    && ldconfig

ENV PATH=/usr/local/bin:$PATH
ENV VERSION=${VERSION}

USER root

CMD ["bash"]
