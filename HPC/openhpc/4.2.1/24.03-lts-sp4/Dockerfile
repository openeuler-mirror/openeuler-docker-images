ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder
ARG VERSION=4.2.1
RUN ARCH="$(uname -m)" && \
    case "${ARCH}" in \
      x86_64) SHA512=136dcb89f73d436a2b0081b130f0c002ab25a77ab2fe904e6d8ada45da7f0b75af29dbe328b31bcf2a75ff48a901a3e75d599f302da8c64e7ed50587ec0a8b34 ;; \
      aarch64) SHA512=8b0e2ac4994c2dfa83813080717a3bc6e6517f138f5fe2e315fe19c42108ab7650a560bdadfcc5b427746a9fe354ad785c5fa1403ad38a36d3548bae4c520992 ;; \
      *) echo "unsupported architecture: ${ARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
         -o /tmp/ohpc-release.rpm \
         "https://repos.openhpc.community/OpenHPC/4/openEuler_24.03/${ARCH}/ohpc-release-4-1.oe2403.${ARCH}.rpm" && \
    echo "${SHA512}  /tmp/ohpc-release.rpm" | sha512sum -c -

FROM ${BASE}
ARG VERSION=4.2.1
COPY --from=builder /tmp/ohpc-release.rpm /tmp/ohpc-release.rpm
RUN dnf install -y /tmp/ohpc-release.rpm && \
    rm -f /tmp/ohpc-release.rpm
RUN dnf install -y \
      unzip jq procps-ng iproute bind-utils findutils \
      iputils vim rsync git && \
    dnf clean all
RUN dnf install -y \
      ohpc-base lmod-ohpc && \
    dnf clean all
RUN dnf install -y munge && \
    /usr/sbin/mungekey && \
    chown -v munge:munge /etc/munge/munge.key && \
    install -v -dp --owner munge --group munge /run/munge && \
    dnf clean all
USER root
CMD ["/bin/bash"]
