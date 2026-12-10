ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

# IRVSP is published without release tags, so the build is pinned to a fixed
# commit and the commit is used as the version of this image.
ARG VERSION=3dd4dad

RUN yum install -y \
        gcc-gfortran gcc gcc-c++ make which wget tar \
        openblas-devel lapack-devel && \
    yum clean all && rm -rf /var/cache/yum

WORKDIR /opt
RUN wget -q https://github.com/zjwang11/IRVSP/raw/${VERSION}/src_irvsp_v2.tar.gz && \
    tar xzf src_irvsp_v2.tar.gz && \
    mv src_irvsp_v2_release /opt/irvsp && \
    rm -f src_irvsp_v2.tar.gz
WORKDIR /opt/irvsp
RUN sed -i \
        -e 's/^F90 * = *ifort/F90 = gfortran/' \
        -e 's/^LINKER * = *\$(F90)/LINKER = \$(F90)/' \
        -e 's/FLAGS * = *-g -traceback/FLAGS = -O2 -ffree-line-length-none -g/' \
        -e 's/-fpp -DIRVSPDATA/-cpp -DIRVSPDATA -ffree-line-length-none/' \
        -e 's/ifort -assume byterecl -c/\$(F90) -cpp -DIRVSPDATA -O2 -ffree-line-length-none -c/' \
        -e 's/\$(F90) -c -FR/\$(F90) -c -ffree-form -ffree-line-length-none/' \
        Makefile && \
    sed -i 's/STOP"/STOP "/' nonsymm.f90 && \
    sed -i \
        -e 's/IF(\.not\. IR) WRITE(67/IF(IR.EQ.0) WRITE(67/' \
        -e 's/IF( IR) WRITE(67/IF(IR.NE.0) WRITE(67/' \
        -e 's/IF(\.not\. IR) WRITE(68/IF(IR.EQ.0) WRITE(68/' \
        -e 's/IF( IR) WRITE(68/IF(IR.NE.0) WRITE(68/' \
        nonsymm.f90 && \
    sed -i 's/== *\.true\./.eqv. .true./g; s/== *\.false\./.eqv. .false./g' addsign.f90 && \
    make
RUN cp /opt/irvsp/irvsp /usr/local/bin/irvsp

WORKDIR /opt
RUN wget -q https://github.com/zjwang11/IRVSP/raw/${VERSION}/src_trace_v2.tar.gz && \
    tar xzf src_trace_v2.tar.gz && \
    mv src_trace_v2 /opt/vasp2trace && \
    rm -f src_trace_v2.tar.gz
WORKDIR /opt/vasp2trace
RUN wget -q https://github.com/zjwang11/IRVSP/raw/${VERSION}/vasp2trace_gfortran.Makefile && \
    cp vasp2trace_gfortran.Makefile Makefile && \
    sed -i 's/FLAGS  =  -g/FLAGS  =  -O2 -g -ffree-line-length-none/' Makefile && \
    make && \
    cp vasp2trace /usr/local/bin/vasp2trace

ENV IRVSPDATA=/opt/irvsp
WORKDIR /workspace
CMD ["/bin/bash"]
