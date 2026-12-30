ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=2.4.1
RUN dnf install -y \
      gcc make \
      pkgconf glib2-devel && \
    dnf clean all
RUN curl -fSL --connect-timeout 30 --max-time 360 --retry 3 --retry-delay 5 \
      -o /tmp/wise2.tar.gz "https://www.ebi.ac.uk/~birney/wise${VERSION}.tar.gz" && \
    echo "240e2b12d6cd899040e2efbcb85b0d3c10245c255f3d07c1db45d0af5a4d5fa1  /tmp/wise2.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/wise2.tar.gz -C /opt && \
    cd /opt/wise${VERSION}/src && \
    for f in makefile corba/makefile dnaindex/assembly/makefile dnaindex/makefile dynlibsrc/makefile models/makefile network/makefile other_programs/makefile snp/makefile; do \
      sed -i 's/glib-config --cflags/pkg-config --cflags glib-2.0/g; s/glib-config --libs/pkg-config --libs glib-2.0/g' "$f"; \
    done && \
    sed -i 's/isnumber/isdigit/g' models/phasemodel.c && \
    sed -i 's/getline/getlineSeq/g' HMMer2/sqio.c && \
    sed -i 's/csh welcome.csh//g' makefile && \
    make all -j$(nproc) && \
    mkdir -p /opt/wise2/bin /opt/wise2/share && \
    install -m 0755 bin/* /opt/wise2/bin/ && \
    cp -a /opt/wise${VERSION}/wisecfg /opt/wise2/share/wisecfg
FROM ${BASE}
RUN dnf install -y glib2 && \
    dnf clean all
COPY --from=builder /opt/wise2/bin /usr/local/bin
COPY --from=builder /opt/wise2/share/wisecfg /usr/local/share/wise2/wisecfg
ENV WISECONFIGDIR=/usr/local/share/wise2/wisecfg
USER root
WORKDIR /workspace
CMD ["/bin/bash"]
