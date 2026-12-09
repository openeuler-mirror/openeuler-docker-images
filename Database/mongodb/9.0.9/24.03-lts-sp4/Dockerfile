ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG TARGETARCH
ARG VERSION=9.0.9
ARG MONGOSH_VERSION=2.6.0

RUN dnf install -y \
      curl tar gzip \
      coreutils && \
    dnf clean all

RUN ARCH="${TARGETARCH:-$(uname -m)}"; \
    case "${ARCH}" in \
      amd64|x86_64) \
        MONGO_ARCH=x86_64; \
        MONGOSH_ARCH=x64; \
        MONGO_SHA256=e7a4e090f012b2d9f44c4c9f5f035100e1833ea4aa0f2bf5419b52b335cb052c ;; \
      arm64|aarch64) \
        MONGO_ARCH=aarch64; \
        MONGOSH_ARCH=arm64; \
        MONGO_SHA256=54e97fc3de99b2d89e1221d44fe4113b223e30931dd5dc791e5ace9dd3b28083 ;; \
      *) \
        echo "Unsupported architecture: ${ARCH}" >&2; \
        exit 1 ;; \
    esac; \
    curl -fSL --connect-timeout 30 --retry 3 -o /tmp/mongodb.tgz \
      "https://fastdl.mongodb.org/linux/mongodb-linux-${MONGO_ARCH}-ubuntu2204-${VERSION}.tgz" && \
    echo "${MONGO_SHA256}  /tmp/mongodb.tgz" | sha256sum -c - && \
    mkdir -p /opt/mongodb && \
    tar -xzf /tmp/mongodb.tgz -C /opt/mongodb --strip-components=1 && \
    curl -fSL --connect-timeout 30 --retry 3 -o /tmp/mongosh.tgz \
      "https://downloads.mongodb.com/compass/mongosh-${MONGOSH_VERSION}-linux-${MONGOSH_ARCH}.tgz" && \
    mkdir -p /opt/mongosh && \
    tar -xzf /tmp/mongosh.tgz -C /opt/mongosh --strip-components=1 && \
    rm -f /tmp/mongodb.tgz /tmp/mongosh.tgz

FROM ${BASE}

ARG VERSION=9.0.9

RUN dnf install -y \
      libcurl openssl-libs \
      shadow && \
    dnf clean all && \
    groupadd -r mongodb && \
    useradd -r -g mongodb -d /var/lib/mongodb -s /sbin/nologin mongodb && \
    mkdir -p /data/db /data/configdb /var/lib/mongodb && \
    chown -R mongodb:mongodb /data/db /data/configdb /var/lib/mongodb

COPY --from=builder /opt/mongodb /opt/mongodb
COPY --from=builder /opt/mongosh /opt/mongosh

RUN ln -s /opt/mongodb/bin/mongod /usr/local/bin/mongod && \
    ln -s /opt/mongodb/bin/mongos /usr/local/bin/mongos && \
    ln -s /opt/mongosh/bin/mongosh /usr/local/bin/mongosh && \
    mkdir -p /usr/share/licenses/mongodb && \
    cp /opt/mongodb/LICENSE-Community.txt /opt/mongodb/MPL-2 /opt/mongodb/THIRD-PARTY-NOTICES /usr/share/licenses/mongodb/ && \
    cp /opt/mongosh/LICENSE-mongosh /opt/mongosh/LICENSE-crypt-library /opt/mongosh/THIRD_PARTY_NOTICES /usr/share/licenses/mongodb/

ENV HOME=/var/lib/mongodb

VOLUME ["/data/db", "/data/configdb"]

EXPOSE 27017

USER mongodb

HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD mongosh --quiet --host 127.0.0.1 --port 27017 --eval "db.adminCommand({ping:1}).ok" | grep -q 1

ENTRYPOINT ["mongod", "--bind_ip_all"]
