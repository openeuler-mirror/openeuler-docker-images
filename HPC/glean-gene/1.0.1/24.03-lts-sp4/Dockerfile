ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=1.0.1
RUN dnf install -y \
      gcc make \
      tar gzip curl \
      perl \
      perl-DBI perl-DBD-MySQL \
      perl-YAML perl-Storable perl-Getopt-Long \
      perl-Algorithm-Diff perl-Module-Pluggable \
      perl-IPC-Run perl-List-MoreUtils \
      perl-Data-Dumper perl-Clone perl-Scalar-List-Utils \
      perl-XML-Parser perl-XML-Writer && \
    dnf clean all
RUN set -eux; \
    mkdir -p /tmp/build; \
    cd /tmp/build; \
    curl -fSL --connect-timeout 20 --max-time 300 --retry 3 --retry-delay 5 \
      -o BioPerl-1.7.8.tar.gz \
      https://cpan.metacpan.org/authors/id/C/CJ/CJFIELDS/BioPerl-1.7.8.tar.gz; \
    echo "c490a3be7715ea6e4305efd9710e5edab82dabc55fd786b6505b550a30d71738  BioPerl-1.7.8.tar.gz" | sha256sum -c -; \
    curl -fSL --connect-timeout 20 --max-time 300 --retry 3 --retry-delay 5 \
      -o Bio-Coordinate-1.007001.tar.gz \
      https://cpan.metacpan.org/authors/id/C/CJ/CJFIELDS/Bio-Coordinate-1.007001.tar.gz; \
    echo "63c0a652ec60a2a905d71c85c08b96fcfb12fc784cac8a5d029eb9647d45d619  Bio-Coordinate-1.007001.tar.gz" | sha256sum -c -; \
    curl -fSL --connect-timeout 20 --max-time 300 --retry 3 --retry-delay 5 \
      -o Bio-DB-GFF-1.7.4.tar.gz \
      https://cpan.metacpan.org/authors/id/C/CJ/CJFIELDS/Bio-DB-GFF-1.7.4.tar.gz; \
    echo "9becc9df6f6b7c5174aa0b818e7c6a0f2feb92aacf3ac2bd94071edc65b81267  Bio-DB-GFF-1.7.4.tar.gz" | sha256sum -c -; \
    mkdir -p BioPerl-1.7.8 Bio-Coordinate-1.007001 Bio-DB-GFF-1.7.4; \
    tar -xzf BioPerl-1.7.8.tar.gz -C BioPerl-1.7.8 --strip-components=1; \
    tar -xzf Bio-Coordinate-1.007001.tar.gz -C Bio-Coordinate-1.007001 --strip-components=1; \
    tar -xzf Bio-DB-GFF-1.7.4.tar.gz -C Bio-DB-GFF-1.7.4 --strip-components=1; \
    cd BioPerl-1.7.8 && perl Makefile.PL && make -j"$(nproc)" && make install; \
    cd /tmp/build/Bio-Coordinate-1.007001 && perl Makefile.PL && make -j"$(nproc)" && make install; \
    cd /tmp/build/Bio-DB-GFF-1.7.4 && perl Makefile.PL && make -j"$(nproc)" && make install
RUN set -eux; \
    GLEAN_TARBALL="glean-$(printf '%s' "${VERSION}" | tr '.' '-').tar.gz"; \
    curl -fSL --connect-timeout 20 --max-time 300 --retry 3 --retry-delay 5 \
      -o "/tmp/build/${GLEAN_TARBALL}" \
      "https://sourceforge.net/projects/glean-gene/files/GLEAN/glean-$(printf '%s' "${VERSION}" | tr '.' '-')/${GLEAN_TARBALL}/download"; \
    echo "461079d5e44f97e745db5f66ed453a1d74701081c84bc5fba942bc436d337e5f  /tmp/build/${GLEAN_TARBALL}" | sha256sum -c -; \
    mkdir -p /opt/glean; \
    tar -xzf "/tmp/build/${GLEAN_TARBALL}" -C /opt/glean --strip-components=1

FROM ${BASE}
ARG VERSION=1.0.1
RUN dnf install -y \
      R \
      perl \
      perl-DBI perl-DBD-MySQL \
      perl-YAML perl-Storable perl-Getopt-Long \
      perl-Algorithm-Diff perl-Module-Pluggable \
      perl-IPC-Run perl-List-MoreUtils \
      perl-Data-Dumper perl-Clone perl-Scalar-List-Utils \
      perl-XML-Parser perl-XML-Writer && \
    dnf clean all
COPY --from=builder /usr/local /usr/local
COPY --from=builder /opt/glean /opt/glean
ENV PATH=/opt/glean/bin:${PATH}
WORKDIR /workspace
USER root
CMD ["/bin/bash"]
