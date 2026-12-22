ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.0.0

RUN dnf install -y \
      gcc make \
      libpq-devel postgresql-server-devel \
      openEuler-rpm-config \
      curl tar gzip \
    && dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 -o /tmp/pgvector.tar.gz \
      https://github.com/pgvector/pgvector/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /tmp/pgvector && \
    tar -xzf /tmp/pgvector.tar.gz -C /tmp/pgvector --strip-components=1 && \
    cd /tmp/pgvector && \
    make PG_CONFIG=/usr/bin/pg_config with_llvm=no -j"$(nproc)" && \
    make PG_CONFIG=/usr/bin/pg_config with_llvm=no install DESTDIR=/pkg && \
    mkdir -p /usr/share/doc/pgvector && \
    cp LICENSE README.md /usr/share/doc/pgvector/ && \
    rm -rf /tmp/pgvector.tar.gz /tmp/pgvector

FROM ${BASE}

RUN dnf install -y \
      postgresql \
      postgresql-server \
    && dnf clean all && \
    mkdir -p /docker-entrypoint-initdb.d && \
    chown postgres:postgres /docker-entrypoint-initdb.d

COPY --from=builder /pkg/usr/ /usr/
COPY --from=builder /usr/share/doc/pgvector /usr/share/doc/pgvector
COPY entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod 755 /usr/local/bin/docker-entrypoint.sh

USER root

ENV PGDATA=/var/lib/pgsql/data
VOLUME /var/lib/pgsql/data

EXPOSE 5432
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["postgres"]

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=5 \
  CMD psql -h /var/run/postgresql -U "${POSTGRES_USER:-postgres}" -d "${POSTGRES_DB:-postgres}" -c "SELECT 1" > /dev/null 2>&1 || exit 1
