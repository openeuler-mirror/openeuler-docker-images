ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=5.3
ARG TARGETARCH

RUN dnf install -y \
      curl ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN if [ "${TARGETARCH}" = "arm64" ]; then \
      dnf install -y \
        gcc gcc-c++ make \
      && dnf clean all \
      && rm -rf /var/cache/dnf; \
    fi

RUN if [ "${TARGETARCH}" = "amd64" ]; then \
      ASSET="muscle-linux-x86.v${VERSION}"; \
      curl -fSL --connect-timeout 30 --max-time 360 --retry 3 --retry-delay 5 \
        -o /tmp/muscle \
        "https://github.com/rcedgar/muscle/releases/download/v${VERSION}/${ASSET}" && \
      install -m 0755 /tmp/muscle /usr/local/bin/muscle; \
    elif [ "${TARGETARCH}" = "arm64" ]; then \
      curl -fSL --connect-timeout 30 --max-time 360 --retry 3 --retry-delay 5 \
        -o /tmp/muscle-src.tar.gz \
        "https://github.com/rcedgar/muscle/archive/refs/tags/v${VERSION}.tar.gz" && \
      mkdir -p /tmp/muscle-src && \
      tar -xzf /tmp/muscle-src.tar.gz -C /tmp/muscle-src --strip-components=1 && \
      cd /tmp/muscle-src/src && \
      curl -fSL --connect-timeout 30 --max-time 120 --retry 3 --retry-delay 5 \
        -o vcxproj_make.py \
        "https://raw.githubusercontent.com/rcedgar/vcxproj_make/806d016/vcxproj_make.py" && \
      chmod +x vcxproj_make.py && \
      MAKEFLAGS='LDFLAGS=-ffast-math\ -march=native\ -O3\ -fopenmp' ./vcxproj_make.py --openmp && \
      g++ -ffast-math -march=native -O3 -DNDEBUG -fopenmp -D__x86_64__ -c -o o/myutils.o myutils.cpp && \
      g++ -ffast-math -march=native -O3 -fopenmp o/*.o -o ../bin/muscle && \
      strip ../bin/muscle && \
      install -m 0755 ../bin/muscle /usr/local/bin/muscle; \
    else \
      echo "Unsupported architecture: ${TARGETARCH}" && exit 1; \
    fi

FROM ${BASE}

COPY --from=builder /usr/local/bin/muscle /usr/local/bin/muscle

USER root
WORKDIR /workspace
CMD ["/bin/bash"]
