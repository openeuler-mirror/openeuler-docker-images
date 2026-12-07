ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.1.5
ARG ESCOMP_CONTAINERS_COMMIT=c48f872d5b4bbdc90ca9e1159d6c276d87407e09

RUN dnf install -y libcurl-devel m4 zlib-devel git perl make gcc g++ gfortran wget \
        mpich mpich-devel hdf5 hdf5-devel netcdf netcdf-devel && \
    dnf clean all && \
    ln -sf /usr/bin/python3 /usr/bin/python

ENV PATH=/usr/lib64/mpich/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    LD_LIBRARY_PATH=/usr/local/lib:/usr/lib64/mpich/lib

WORKDIR /tmp/sources

# Install all dependecy
RUN wget -O netcdf-fortran.tar.gz https://github.com/Unidata/netcdf-fortran/archive/refs/tags/v4.5.3.tar.gz && \
    echo "c6da30c2fe7e4e614c1dff4124e857afbd45355c6798353eccfa60c0702b495a  netcdf-fortran.tar.gz" | sha256sum -c - && \
    mkdir netcdf-fortran && tar -zvxf netcdf-fortran.tar.gz -C netcdf-fortran --strip-components=1 && \
    cd netcdf-fortran && \
    LDFLAGS="-L/usr/local/lib" \
    CPPFLAGS="-I/usr/local/include" \
    LD_LIBRARY_PATH=/usr/local/lib:/usr/lib64:${LD_LIBRARY_PATH} \
    ./configure --prefix=/usr/local && \
    make -j "$(nproc)" install && \
    ldconfig
RUN wget -O pnetcdf-1.12.1.tar.gz https://parallel-netcdf.github.io/Release/pnetcdf-1.12.1.tar.gz && \
    echo "56f5afaa0ddc256791c405719b6436a83b92dcd5be37fe860dea103aee8250a2  pnetcdf-1.12.1.tar.gz" | sha256sum -c - && \
    tar zxf pnetcdf-1.12.1.tar.gz && \
    cd pnetcdf-1.12.1 && \
    ./configure \
        --prefix=/usr/local \
        FCFLAGS="-w -fallow-argument-mismatch -O2" \
        FFLAGS="-w -fallow-argument-mismatch -O2" && \
    make -j "$(nproc)" install && \
    ldconfig && \
    rm -rf /tmp/sources

# Install cesm2
WORKDIR /opt/ncar
RUN dnf install -y subversion cmake lapack-devel blas-devel perl-XML-LibXML && \
    dnf clean all && \
    mkdir -p /root/.subversion && \
    printf '[global]\nssl-trust-default-ca = yes\ntrust-server-cert-failures = unknown-ca,cn-mismatch,expired,not-yet-valid,other\n' > /root/.subversion/servers && \
    git clone -b release-cesm${VERSION} https://github.com/ESCOMP/cesm.git cesm2 && \
    cd cesm2 && \
    ./manage_externals/checkout_externals 

# Set up the environment - create the group and user, the shell variables, the input data directory and access:
RUN echo 'export CESMDATAROOT=${HOME}' | tee /etc/profile.d/escomp.sh && \
    echo 'export CIME_MACHINE=container' | tee -a /etc/profile.d/escomp.sh && \
    echo 'export USER=$(whoami)' | tee -a /etc/profile.d/escomp.sh && \
    echo 'export PS1="[\u@cesm \W]\$ "' | tee -a /etc/profile.d/escomp.sh && \
    echo 'ulimit -s unlimited' | tee -a /etc/profile.d/escomp.sh && \
    echo 'export PATH=${PATH}:/opt/ncar/cesm2/cime/scripts' | tee -a /etc/profile.d/escomp.sh && \
    echo 'export PATH=/usr/lib64/mpich/bin:${PATH}' | tee -a /etc/profile.d/escomp.sh && \
    echo 'export LD_LIBRARY_PATH=/usr/local/lib:/usr/lib64/mpich/lib:${LD_LIBRARY_PATH}' | tee -a /etc/profile.d/escomp.sh

# Get config files (CESM 2.1 series, see ESCOMP-Containers CESM/2.1/Dockerfile)
RUN git clone https://github.com/ESCOMP/ESCOMP-Containers.git /containers && \
    cd /containers && git checkout ${ESCOMP_CONTAINERS_COMMIT} && \
    cp -rf /containers/CESM/2.1/Files/config_machines.xml /opt/ncar/cesm2/cime/config/cesm/machines/ && \
    cp -rf /containers/CESM/2.1/Files/config_inputdata.xml /opt/ncar/cesm2/cime/config/cesm/ && \
    cp -rf /containers/CESM/2.1/Files/case_setup.py /opt/ncar/cesm2/cime/scripts/lib/CIME/case/case_setup.py && \
    rm -rf /containers

COPY config_compilers.xml /opt/ncar/cesm2/cime/config/cesm/machines/

ENV CESMROOT=/opt/ncar/cesm2 

CMD ["/bin/bash", "-l"]
