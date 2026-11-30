ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=5.78-109.0
RUN yum install -y \
        java-11-openjdk-headless python3 perl wget curl \
        pcre2-devel libgomp which && \
    yum clean all && rm -rf /var/cache/yum
RUN ln -sf /usr/bin/python3 /usr/bin/python
WORKDIR /opt
RUN curl -L -o interproscan-core-${VERSION}.tar.gz \
        https://ftp.ebi.ac.uk/pub/software/unix/iprscan/5/${VERSION}/alt/interproscan-core-${VERSION}.tar.gz && \
    curl -L -o interproscan-core-${VERSION}.tar.gz.md5 \
        https://ftp.ebi.ac.uk/pub/software/unix/iprscan/5/${VERSION}/alt/interproscan-core-${VERSION}.tar.gz.md5 && \
    md5sum -c interproscan-core-${VERSION}.tar.gz.md5 && \
    tar -zxf interproscan-core-${VERSION}.tar.gz && \
    rm interproscan-core-${VERSION}.tar.gz interproscan-core-${VERSION}.tar.gz.md5 && \
    mv /opt/interproscan-${VERSION} /opt/interproscan
WORKDIR /opt/interproscan
RUN sed -i 's|^temporary\.file\.directory=temp/|temporary.file.directory=/temp/|' interproscan.properties && \
    mkdir -p /temp
ENV PATH=/opt/interproscan:$PATH
WORKDIR /workspace
CMD ["/bin/bash"]
