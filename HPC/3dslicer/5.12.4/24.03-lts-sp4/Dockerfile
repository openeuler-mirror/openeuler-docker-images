ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=5.12.4
ARG BRANCH=v${VERSION}
ARG TARGETARCH
ARG SLICER_COMMIT=4e21c19d8360242d88d6ca2490bf52400441b8e1
ARG CTKAPPLAUNCHER_COMMIT=b273435e5c244e213c3b53040aae468a2d51d39c
ARG TBB_COMMIT=f1862f38f83568d96e814e469ab61f88336cc595

RUN yum install -y \
        git gcc g++ make cmake patch \
        python3 python3-devel python3-pip python3-setuptools \
        qt5-devel qt5-qtbase-devel qt5-qtx11extras-devel qt5-qtmultimedia-devel \
        qt5-qtsvg-devel qt5-qtwebengine-devel qt5-qtxmlpatterns-devel qt5-qttools-devel \
        qt5-qtbase-private-devel libXt-devel openssl-devel hwloc hwloc-devel && \
    python3 -m pip install --no-cache-dir \
        numpy==2.4.6 scipy==1.17.1 \
        packaging==26.2 pyparsing==3.3.2 wheel==0.47.0 nose==1.3.7 \
        certifi==2026.5.20 idna==3.16 chardet==5.2.0 \
        charset-normalizer==3.4.7 urllib3==2.7.0 requests==2.34.2 \
        pydicom==3.0.2 six==1.17.0 pillow==12.2.0 retrying==1.4.2 \
        dicomweb-client==0.61.0 dcmqi==0.4.0 highdicom==0.27.0 \
        pyjpegls==1.5.1 typing_extensions==4.15.0 && \
    yum clean all

# PythonQt's wrapper generator uses its own preprocessor, which needs the
# system include directory to resolve glibc headers referenced by Qt's
# qconfig.h (e.g. <bits/wordsize.h>). Without it the generator silently emits
# zero classes and the generated wrapper sources are missing when PythonQt is
# configured, failing with "PythonQt: missing generated wrapper sources".
ENV PYTHONQT_INCLUDE=/usr/include

COPY build-tbb.sh /opt/
COPY build-Slicer.sh /opt/
COPY build-CTKAppLauncher.sh /opt/
COPY slicer-arm64.patch /opt/

WORKDIR /opt/
RUN sed -i 's|-DSlicer_USE_SYSTEM_QT:BOOL=ON \\|-DSlicer_USE_SYSTEM_QT:BOOL=ON \\\n  -DSlicer_USE_SYSTEM_python:BOOL=ON \\\n  -DSlicer_REQUIRED_PYTHON_VERSION:STRING=3.11.6 \\|' /opt/build-Slicer.sh && \
    git init /opt/CTKAppLauncher && \
    git -C /opt/CTKAppLauncher remote add origin https://github.com/commontk/AppLauncher && \
    git -C /opt/CTKAppLauncher fetch --depth 1 origin ${CTKAPPLAUNCHER_COMMIT} && \
    git -C /opt/CTKAppLauncher checkout --detach FETCH_HEAD && \
    git init /opt/tbb && \
    git -C /opt/tbb remote add origin https://github.com/uxlfoundation/oneTBB.git && \
    git -C /opt/tbb fetch --depth 1 origin ${TBB_COMMIT} && \
    git -C /opt/tbb checkout --detach FETCH_HEAD && \
    git init /opt/Slicer && \
    git -C /opt/Slicer remote add origin https://github.com/Slicer/Slicer && \
    git -C /opt/Slicer fetch origin ${SLICER_COMMIT} && \
    git -C /opt/Slicer checkout --detach FETCH_HEAD && \
    ./build-CTKAppLauncher.sh && \
    ./build-tbb.sh && \
    ./build-Slicer.sh ${BRANCH} /opt/slicer-arm64.patch && \
    cd /opt/Slicer-Release/Slicer-build && \
    QT_QPA_PLATFORM=offscreen QT_XCB_FORCE_SOFTWARE_OPENGL=1 LIBGL_ALWAYS_SOFTWARE=1 \
        ./Slicer --no-main-window --disable-modules --ignore-slicerrc \
        --python-code "import re, slicer; exit(0 if re.fullmatch(r'5\.12\.4(-[0-9]{4}-[0-9]{2}-[0-9]{2})?', slicer.app.applicationVersion) else 1)"
