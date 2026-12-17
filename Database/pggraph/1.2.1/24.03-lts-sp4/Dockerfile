ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE AS builder

ARG VERSION=1.2.1
ARG PG_MAJOR=17
ARG PGRX_VERSION=0.19.1
ARG PG_CRON_VERSION=1.6.8
ARG SOURCE_SHA256=55cf9548ae9ed09079af7d92f8fa6fe0129a9f8a0fe0bf0751eb39016ecc4141

ENV CARGO_HTTP_TIMEOUT=120 \
    CARGO_NET_RETRY=5 \
    LIBCLANG_PATH=/usr/lib64 \
    PATH=/root/.cargo/bin:$PATH

RUN dnf install -y \
      gcc gcc-c++ make cmake pkgconf-pkg-config \
      rust cargo rustfmt clang-devel llvm-devel \
      openEuler-rpm-config \
      openssl-devel krb5-devel libicu-devel libxml2-devel libxslt-devel \
      readline-devel zlib-devel \
      postgresql-${PG_MAJOR} postgresql-${PG_MAJOR}-server \
      postgresql-${PG_MAJOR}-server-devel postgresql-${PG_MAJOR}-private-devel \
      curl unzip which && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 \
      -o /tmp/pgGraph-${VERSION}.zip \
      https://github.com/Evokoa/pgGraph/releases/download/v${VERSION}/pgGraph-${VERSION}.zip && \
    echo "${SOURCE_SHA256}  /tmp/pgGraph-${VERSION}.zip" | sha256sum -c - && \
    unzip -q /tmp/pgGraph-${VERSION}.zip -d /src && \
    rm -f /tmp/pgGraph-${VERSION}.zip

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 \
      -o /tmp/pg_cron.tar.gz \
      https://github.com/citusdata/pg_cron/archive/refs/tags/v${PG_CRON_VERSION}.tar.gz && \
    mkdir -p /src/pg_cron && \
    tar -xzf /tmp/pg_cron.tar.gz -C /src/pg_cron --strip-components=1 && \
    rm -f /tmp/pg_cron.tar.gz && \
    make -C /src/pg_cron PG_CONFIG=/usr/bin/pg_config -j "$(nproc)" && \
    make -C /src/pg_cron PG_CONFIG=/usr/bin/pg_config install

RUN cargo install cargo-pgrx --version "${PGRX_VERSION}" --locked

RUN cargo pgrx init --pg${PG_MAJOR}=/usr/bin/pg_config && \
    cd /src/pgGraph-${VERSION}/graph && \
    cargo pgrx install --release --no-default-features --features pg${PG_MAJOR} --pg-config /usr/bin/pg_config

FROM $BASE

ARG PG_MAJOR=17

RUN dnf install -y \
      postgresql-${PG_MAJOR} postgresql-${PG_MAJOR}-server \
      shadow-utils && \
    dnf clean all && \
    mkdir -p /var/run/postgresql /var/lib/pgsql/data /usr/share/licenses/pggraph /docker-entrypoint-initdb.d && \
    chown postgres:postgres /var/run/postgresql /var/lib/pgsql/data

COPY --from=builder /usr/share/pgsql/extension/graph* /usr/share/pgsql/extension/
COPY --from=builder /usr/lib64/pgsql/graph.so /usr/lib64/pgsql/
COPY --from=builder /usr/share/pgsql/extension/pg_cron* /usr/share/pgsql/extension/
COPY --from=builder /usr/lib64/pgsql/pg_cron.so /usr/lib64/pgsql/
COPY --from=builder /src/pgGraph-1.2.1/LICENSE /src/pgGraph-1.2.1/NOTICE /usr/share/licenses/pggraph/
COPY --from=builder /src/pgGraph-1.2.1/docker/init/01-create-extensions-and-schedule.sql /docker-entrypoint-initdb.d/
COPY entrypoint.sh /usr/local/bin/pggraph-entrypoint.sh
RUN chmod 0755 /usr/local/bin/pggraph-entrypoint.sh

ENV PGDATA=/var/lib/pgsql/data \
    POSTGRES_DB=graph

EXPOSE 5432
VOLUME /var/lib/pgsql/data

USER postgres

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=5 \
    CMD psql -h /var/run/postgresql -U "${POSTGRES_USER:-postgres}" -d "${POSTGRES_DB:-graph}" -tAc "SELECT count(*) FROM pg_extension WHERE extname IN ('graph', 'pg_cron')" | grep -q '^2$'

ENTRYPOINT ["/usr/local/bin/pggraph-entrypoint.sh"]
CMD ["postgres", "-c", "shared_preload_libraries=pg_cron,graph", "-c", "cron.database_name=graph"]
