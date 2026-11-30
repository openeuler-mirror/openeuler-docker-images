ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

# KOBAS has no release tags on GitHub, so the build is pinned to a fixed
# commit and the commit is used as the version of this image.
ARG VERSION=9f48f2c

RUN dnf install -y git python3 python3-pip && \
    dnf install -y python3-numpy python3-scipy python3-statsmodels && \
    dnf clean all && rm -rf /var/cache/dnf

RUN python3 -m pip install --no-cache-dir "biopython>=1.70" Cheetah3

WORKDIR /opt
RUN git clone https://github.com/xmao/kobas && \
    cd kobas && \
    git checkout ${VERSION} && \
    rm -rf .git && \
    sed -i 's/^import ConfigParser$/import configparser as ConfigParser/' kobas/config.py && \
    sed -i "s/os.environ.has_key('HOME')/'HOME' in os.environ/" kobas/config.py && \
    sed -i 's/print "Error: configuration not exist."/print("Error: configuration not exist.")/' kobas/config.py && \
    sed -i 's/print "No option"/print("No option")/' kobas/config.py && \
    sed -i -E 's/raise IOError, (.+)$/raise IOError(\1)/' scripts/kobasinit.py && \
    find . -name __pycache__ -type d -exec rm -rf {} + ; \
    python3 -m pip install --no-cache-dir . && \
    cp data/kobasrc /etc/kobasrc && \
    mkdir -p /usr/share/kobas && cp -r data/template /usr/share/kobas/template

RUN python3 -c "from kobas import config, dbutils, discover, exception" && \
    pathfind.py -h 2>&1 | grep -q "Usage" && \
    kobasinit.py -h 2>&1 | grep -q "Usage"

WORKDIR /workspace
CMD ["/bin/bash"]
