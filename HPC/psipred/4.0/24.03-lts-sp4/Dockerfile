ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=4.0
RUN dnf install -y \
      gcc make \
      curl tar ca-certificates && \
    dnf clean all
WORKDIR /src
RUN curl -fSL --connect-timeout 30 --retry 3 -o psipred.tar.gz \
      https://github.com/psipred/psipred/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -xzf psipred.tar.gz --strip-components=1 && \
    cd src && \
    make CFLAGS="-O2" && \
    make install

FROM ${BASE}
RUN dnf install -y tcsh && \
    dnf clean all
COPY --from=builder /src/bin /opt/psipred/bin
COPY --from=builder /src/data /opt/psipred/data
COPY --from=builder /src/example /opt/psipred/example
COPY --from=builder /src/runpsipred /opt/psipred/runpsipred
COPY --from=builder /src/runpsipred_single /opt/psipred/runpsipred_single
COPY --from=builder /src/LICENSE /opt/psipred/LICENSE
RUN sed -i \
      -e 's|^set execdir = ./bin|set execdir = /opt/psipred/bin|' \
      -e 's|^set datadir = ./data|set datadir = /opt/psipred/data|' \
      /opt/psipred/runpsipred /opt/psipred/runpsipred_single && \
    chmod +x /opt/psipred/runpsipred /opt/psipred/runpsipred_single && \
    ln -s /opt/psipred/bin/psipred /usr/local/bin/psipred && \
    ln -s /opt/psipred/bin/psipass2 /usr/local/bin/psipass2 && \
    ln -s /opt/psipred/bin/chkparse /usr/local/bin/chkparse && \
    ln -s /opt/psipred/bin/seq2mtx /usr/local/bin/seq2mtx && \
    ln -s /opt/psipred/runpsipred /usr/local/bin/runpsipred && \
    ln -s /opt/psipred/runpsipred_single /usr/local/bin/runpsipred_single
ENV PATH="/opt/psipred/bin:${PATH}"
WORKDIR /workspace
USER root
CMD ["/bin/bash"]
