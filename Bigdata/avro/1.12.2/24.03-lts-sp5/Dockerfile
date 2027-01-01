ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM $BASE AS builder

ARG VERSION=1.12.2
RUN dnf install -y python3-pip && \
    dnf clean all
RUN pip install --no-cache-dir --prefix=/opt/avro avro==${VERSION}

FROM $BASE

ARG VERSION=1.12.2
RUN dnf install -y \
      java-1.8.0-openjdk-devel \
      python3-pip && \
    dnf clean all
COPY --from=builder /opt/avro /usr/local
