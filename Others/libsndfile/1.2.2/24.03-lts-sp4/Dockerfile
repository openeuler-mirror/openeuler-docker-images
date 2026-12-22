ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.2.2

RUN test "$(dnf -q repoquery --qf '%{version}' --latest-limit=1 libsndfile)" = "${VERSION}" \
    && printf '%s\n' "${VERSION}" > /version

FROM ${BASE}

ARG VERSION=1.2.2

RUN dnf install -y \
      libsndfile-${VERSION}* \
      libsndfile-devel-${VERSION}* \
      libsndfile-utils-${VERSION}* \
      gcc pkgconf \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /version /usr/local/share/libsndfile-version

USER root

CMD ["bash"]
