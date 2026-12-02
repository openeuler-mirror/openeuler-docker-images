ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN dnf install -y gcc-gfortran make git python3-pip fftw-devel findutils \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN pip3 install numpy scipy

WORKDIR /opt

ARG VERSION=1234604

RUN git clone https://github.com/QijingZheng/vaspwfc.git \
    && cd vaspwfc \
    && sed -i 's/FC= ifort -assume byterecl/FC= gfortran/' Makefile \
    && sed -i 's/FC= gfortran -lfftw3/FC= gfortran/' Makefile \
    && sed -i 's/FC= gfortran/FC= gfortran -lfftw3/' Makefile \
    && make wfc \
    && make gam

RUN git clone https://github.com/QijingZheng/Hefei-NAMD.git \
    && cd Hefei-NAMD \
    && git checkout ${VERSION} \
    && cd src/namd \
    && sed -i 's/FC= ifort -assume byterecl/#FC= ifort -assume byterecl/' Makefile \
    && sed -i 's/#FC= gfortran/FC= gfortran/' Makefile \
    && sed -i 's/FFLAGS= -g -O2/FFLAGS= -g -O2 -ffree-line-length-none/' Makefile \
    && make tdm \
    && cd ../namdK \
    && sed -i 's/FC= ifort -assume byterecl/#FC= ifort -assume byterecl/' Makefile \
    && sed -i 's/#FC= gfortran/FC= gfortran/' Makefile \
    && sed -i 's/FFLAGS= -g -O2  -check bounds -g -traceback/FFLAGS= -g -O2 -ffree-line-length-none/' Makefile \
    && make tdm \
    && cd ../dish \
    && sed -i 's/FC= ifort -assume byterecl/#FC= ifort -assume byterecl/' Makefile \
    && sed -i 's/#FC= gfortran/FC= gfortran/' Makefile \
    && sed -i 's/FFLAGS= -g -O3/FFLAGS= -g -O3 -ffree-line-length-none/' Makefile \
    && make tdm

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN dnf install -y python3-pip fftw libgfortran \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN pip3 install numpy scipy

COPY --from=builder /opt/vaspwfc/vaspwfc /usr/local/bin/
COPY --from=builder /opt/vaspwfc/vaspwfc_gam /usr/local/bin/
COPY --from=builder /opt/Hefei-NAMD/src/namd/namd /usr/local/bin/
COPY --from=builder /opt/Hefei-NAMD/src/namdK/namdk /usr/local/bin/
COPY --from=builder /opt/Hefei-NAMD/src/dish/dish /usr/local/bin/
COPY --from=builder /opt/Hefei-NAMD/scripts /opt/Hefei-NAMD/scripts

WORKDIR /opt/Hefei-NAMD

CMD ["bash"]
