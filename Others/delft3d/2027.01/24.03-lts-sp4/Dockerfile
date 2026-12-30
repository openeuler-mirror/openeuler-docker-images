ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2027.01

RUN dnf install -y \
      gcc gcc-c++ gcc-gfortran make \
      git python3-pip \
      openmpi-devel lapack-devel libuuid-devel \
      curl patchelf bzip2 xz unzip \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN case "$(uname -m)" in \
      x86_64) cmake_url="https://cmake.org/files/v4.3/cmake-4.3.2-linux-x86_64.tar.gz"; cmake_sha="791ae3604841ca03cb3889a3ad89165346e4b180ae3448efd4b0caa9ef46d245" ;; \
      aarch64) cmake_url="https://cmake.org/files/v4.3/cmake-4.3.2-linux-aarch64.tar.gz"; cmake_sha="377079ab739f5765176f427609d9a2015b756ea20d5cba908d279c3731a2f481" ;; \
      *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
    esac && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o /tmp/cmake.tar.gz "$cmake_url" && \
    echo "$cmake_sha  /tmp/cmake.tar.gz" | sha256sum -c - && \
    mkdir -p /opt/cmake && tar -xzf /tmp/cmake.tar.gz -C /opt/cmake --strip-components=1 && \
    rm -f /tmp/cmake.tar.gz

ENV PATH=/opt/cmake/bin:$PATH

RUN python3 -m pip install --no-cache-dir --retries 3 --timeout 60 \
      -i https://pypi.org/simple conan==2.36.0

RUN git config --system http.lowSpeedLimit 1000 && \
    git config --system http.lowSpeedTime 60 && \
    for i in 1 2 3; do \
      git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 clone --depth 1 --branch DIMRset_${VERSION} https://github.com/deltares/delft3d.git /opt/delft3d-src && break; \
      rm -rf /opt/delft3d-src; \
      sleep 5; \
    done && \
    test -d /opt/delft3d-src/.git

WORKDIR /opt/delft3d-src

COPY petsc-gcc.patch /tmp/petsc-gcc.patch

RUN python3 run_conan.py initialize external --ci && \
    python3 -c "import os, pathlib; home = pathlib.Path(os.environ.get('CONAN_HOME', pathlib.Path.home() / '.conan2')); p = home / 'settings_user.yml'; s = p.read_text(); p.write_text(s.replace('fortran_compiler:\n', 'fortran_compiler:\n    gfortran:\n'))" && \
    case "$(uname -m)" in \
      x86_64) conan_arch=x86_64 ;; \
      aarch64) conan_arch=armv8 ;; \
      *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
    esac && \
    printf '[settings]\narch=%s\ncompiler=gcc\ncompiler.cppstd=20\ncompiler.libcxx=libstdc++11\ncompiler.version=12\nfortran_compiler=gfortran\nos=Linux\nos.distro=Alma8\n' "$conan_arch" > "${CONAN_HOME:-$HOME/.conan2}/profiles/oe_gcc" && \
    git apply --unidiff-zero /tmp/petsc-gcc.patch && \
    rm -f conan.lock && \
    conan lock create . \
      --profile:all=oe_gcc \
      --settings:all build_type=Release \
      --lockfile-out=conan.lock \
      --remote=local-recipes \
      --update

RUN case "$(uname -m)" in \
      aarch64) sed -i '98c\    #elif defined(__aarch64__)\nstatic __inline__ unsigned long long rdtsc(void)\n{\n    unsigned long long x;\n    __asm__ __volatile__("mrs %0, cntvct_el0" : "=r"(x));\n    return x;\n}\n    #endif' /opt/delft3d-src/src/utils_lgpl/deltares_common/packages/deltares_common_c/src/cpuinfo.cpp ;; \
    esac

RUN python3 run_conan.py install \
      --output-folder=build_dflowfm_release/conan \
      --build-type=Release \
      --profile=oe_gcc \
      --ci \
      --build-missing && \
    cmake -S src/cmake -B build_dflowfm_release \
      -DCONFIGURATION_TYPE=dflowfm \
      -DCMAKE_INSTALL_PREFIX=/opt/delft3d \
      -DCMAKE_BUILD_TYPE=Release \
      -DDELFT3D_SKIP_TESTS=ON \
      -DDELFT3D_SKIP_DLL=ON && \
    cmake --build build_dflowfm_release --parallel && \
    cmake --install build_dflowfm_release

RUN python3 run_conan.py install \
      --output-folder=build_dimr_release/conan \
      --build-type=Release \
      --profile=oe_gcc \
      --ci \
      --build-missing && \
    cmake -S src/cmake -B build_dimr_release \
      -DCONFIGURATION_TYPE=dimr \
      -DCMAKE_INSTALL_PREFIX=/opt/delft3d \
      -DCMAKE_BUILD_TYPE=Release \
      -DDELFT3D_SKIP_TESTS=ON \
      -DDELFT3D_SKIP_DLL=ON && \
    cmake --build build_dimr_release --parallel && \
    cmake --install build_dimr_release

RUN mkdir -p /opt/delft3d/examples && \
    cp -r /opt/delft3d-src/examples/dflowfm/01_dflowfm_sequential /opt/delft3d/examples/01_dflowfm_sequential && \
    printf '%s\n' "${VERSION}" > /opt/delft3d/VERSION

FROM ${BASE}

ARG VERSION=2027.01

RUN dnf install -y \
      openmpi \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/delft3d /opt/delft3d

ENV D3D_HOME=/opt/delft3d \
    PATH=/opt/delft3d/bin:/usr/lib64/openmpi/bin:$PATH \
    LD_LIBRARY_PATH=/opt/delft3d/lib:/usr/lib64/openmpi/lib:$LD_LIBRARY_PATH

USER root
WORKDIR /opt/delft3d
CMD ["/bin/bash"]
