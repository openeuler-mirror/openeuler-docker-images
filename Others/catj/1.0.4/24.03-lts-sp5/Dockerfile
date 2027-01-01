ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM ${BASE} AS builder

ARG VERSION=1.0.4
RUN dnf install -y \
      nodejs npm && \
    dnf clean all
RUN npm install -g catj@${VERSION}

FROM ${BASE}
RUN dnf install -y \
      nodejs npm && \
    dnf clean all
COPY --from=builder /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/catj/catj.js /usr/local/bin/catj
