ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=1.10.18

WORKDIR /usr/local

RUN curl -fSL --connect-timeout 30 --retry 5 -o apache-ant-${VERSION}-bin.tar.gz \
      https://archive.apache.org/dist/ant/binaries/apache-ant-${VERSION}-bin.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 5 -o apache-ant-${VERSION}-bin.tar.gz.sha512 \
      https://archive.apache.org/dist/ant/binaries/apache-ant-${VERSION}-bin.tar.gz.sha512 && \
    echo "$(cat apache-ant-${VERSION}-bin.tar.gz.sha512)  apache-ant-${VERSION}-bin.tar.gz" | sha512sum -c - && \
    tar -zxf apache-ant-${VERSION}-bin.tar.gz && \
    rm -f apache-ant-${VERSION}-bin.tar.gz apache-ant-${VERSION}-bin.tar.gz.sha512

FROM ${BASE}

ARG VERSION=1.10.18

RUN dnf install -y java-17-openjdk-devel && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/apache-ant-${VERSION} /opt/apache-ant

ENV ANT_HOME=/opt/apache-ant
ENV PATH=${ANT_HOME}/bin:${PATH}
ENV LANG=C.UTF-8

WORKDIR /workspace

USER root

ENTRYPOINT ["ant"]
