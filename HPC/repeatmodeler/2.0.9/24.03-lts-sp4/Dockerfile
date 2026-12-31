ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.0.9
ARG TARGETARCH

RUN dnf install -y \
      gcc gcc-c++ make diffutils cpio \
      zlib-devel bzip2-devel sqlite-devel \
      patch tar gzip bzip2 curl ca-certificates \
      perl perl-devel perl-ExtUtils-MakeMaker \
      perl-File-Which perl-Text-Soundex perl-JSON perl-JSON-PP perl-URI perl-libwww-perl \
      perl-Devel-Size perl-DBI perl-GD perl-podlators perl-File-Temp perl-Digest-MD5 \
      perl-Text-Tabs+Wrap perl-Storable perl-Scalar-List-Utils perl-File-Path \
      perl-Getopt-Long perl-Data-Dumper perl-Time-HiRes perl-Archive-Tar \
      python3 python3-h5py && \
    dnf clean all

RUN mkdir -p /opt/FamDB-Dfam-4.0/Libraries/famdb && \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/famdb.tar.gz https://github.com/Dfam-consortium/FamDB/archive/refs/tags/3.0.0.tar.gz && \
    echo "cad4652696cbd6b3444ef1ea008764e4807eba503410bf24357c4505a5ddb8d4  /tmp/famdb.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/famdb.tar.gz -C /opt/FamDB-Dfam-4.0 --strip-components=1 && \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/dfam40.0.h5.gz https://www.dfam.org/releases/Dfam_4.0/families/FamDB/dfam40.0.h5.gz && \
    echo "bd36979e0500e4fce5e11f4c18ffc09ecb4511626b1028fb6da7bb005cc3fbb3  /tmp/dfam40.0.h5.gz" | sha256sum -c - && \
    gzip -dc /tmp/dfam40.0.h5.gz > /opt/FamDB-Dfam-4.0/Libraries/famdb/dfam40.0.h5 && \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/dfam40.curated.consensus.0.h5.gz https://www.dfam.org/releases/Dfam_4.0/families/FamDB/dfam40.curated.consensus.0.h5.gz && \
    echo "6d7452452a561e8609af3c71bc2519dcfde7bbaf504da5775df509819ede0a01  /tmp/dfam40.curated.consensus.0.h5.gz" | sha256sum -c - && \
    gzip -dc /tmp/dfam40.curated.consensus.0.h5.gz > /opt/FamDB-Dfam-4.0/Libraries/famdb/dfam40.curated.consensus.0.h5 && \
    chmod 0755 /opt/FamDB-Dfam-4.0/famdb.py && \
    rm -f /tmp/famdb.tar.gz /tmp/dfam40.0.h5.gz /tmp/dfam40.curated.consensus.0.h5.gz

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/hmmer.tar.gz https://eddylab.org/software/hmmer/hmmer-3.4.tar.gz && \
    echo "ca70d94fd0cf271bd7063423aabb116d42de533117343a9b27a65c17ff06fbf3  /tmp/hmmer.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/hmmer.tar.gz -C /tmp && \
    cd /tmp/hmmer-3.4 && \
    ./configure --prefix=/opt/hmmer && \
    make -j$(nproc) && \
    make install && \
    rm -rf /tmp/hmmer-3.4 /tmp/hmmer.tar.gz

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/trf.tar.gz https://github.com/Benson-Genomics-Lab/TRF/archive/v4.09.1.tar.gz && \
    echo "516015b625473350c3d1c9b83cac86baea620c8418498ab64c0a67029c3fb28a  /tmp/trf.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/trf.tar.gz -C /tmp && \
    mkdir -p /tmp/TRF-4.09.1/build && \
    cd /tmp/TRF-4.09.1/build && \
    ../configure && \
    make -j$(nproc) && \
    mkdir -p /opt/trf && \
    cp src/trf /opt/trf/trf && \
    chmod 0755 /opt/trf/trf && \
    rm -rf /tmp/TRF-4.09.1 /tmp/trf.tar.gz

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/repeatscout.tar.gz https://github.com/Dfam-consortium/RepeatScout/archive/refs/tags/v1.0.7.tar.gz && \
    echo "aec393f87aa03efdceb9b664e43de102ed7d83ed1c2cbac3ac53e8cda96e08f9  /tmp/repeatscout.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/repeatscout.tar.gz -C /tmp && \
    cd /tmp/RepeatScout-1.0.7 && \
    mv README.md README && \
    make -j$(nproc) CC=gcc && \
    make install CC=gcc INSTDIR=/opt/RepeatScout && \
    rm -rf /tmp/RepeatScout-1.0.7 /tmp/repeatscout.tar.gz

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/recon.tar.gz https://github.com/Dfam-consortium/RECON/archive/refs/tags/1.10.tar.gz && \
    echo "d40bcbe2b842b3bde31e6f460176ea8d1facece89920568f12a1f7abe6a9c42c  /tmp/recon.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/recon.tar.gz -C /tmp && \
    cd /tmp/RECON-1.10 && \
    make -j$(nproc) && \
    make install && \
    mkdir -p /opt/RECON && \
    cp -a bin /opt/RECON/bin && \
    rm -rf /tmp/RECON-1.10 /tmp/recon.tar.gz

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/cdhit.tar.gz https://github.com/weizhongli/cdhit/releases/download/V4.8.1/cd-hit-v4.8.1-2019-0228.tar.gz && \
    echo "26172dba3040d1ae5c73ff0ac6c3be8c8e60cc49fc7379e434cdf9cb1e7415de  /tmp/cdhit.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/cdhit.tar.gz -C /tmp && \
    cd /tmp/cd-hit-v4.8.1-2019-0228 && \
    make -j$(nproc) && \
    mkdir -p /opt/cd-hit && \
    make install PREFIX=/opt/cd-hit && \
    rm -rf /tmp/cd-hit-v4.8.1-2019-0228 /tmp/cdhit.tar.gz

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/genometools.tar.gz https://github.com/genometools/genometools/archive/v1.6.4.tar.gz && \
    echo "eda9cf3a5d63e5017f3c315c5700b0e308c08793d5795bc889350a536369a449  /tmp/genometools.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/genometools.tar.gz -C /tmp && \
    cd /tmp/genometools-1.6.4 && \
    make -j$(nproc) cairo=no && \
    make cairo=no prefix=/opt/genometools install && \
    rm -rf /tmp/genometools-1.6.4 /tmp/genometools.tar.gz

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/mafft.tgz https://mafft.cbrc.jp/alignment/software/mafft-7.471-without-extensions-src.tgz && \
    echo "60f8ec7bab80e00dbb24be65b8000312ffc98ff10eb72fc2219869d1dd382964  /tmp/mafft.tgz" | sha256sum -c - && \
    tar -xzf /tmp/mafft.tgz -C /tmp && \
    cd /tmp/mafft-7.471-without-extensions/core && \
    make -j$(nproc) && \
    make PREFIX=/opt/mafft install && \
    rm -rf /tmp/mafft-7.471-without-extensions /tmp/mafft.tgz

RUN case "${TARGETARCH}" in \
      amd64) NINJA_URL=https://github.com/TravisWheelerLab/ninja/releases/download/v3.0.0/ninja-x86_64-unknown-linux-gnu.tar.gz; NINJA_SHA=dbfc284e9622b7961b92f443cd68af532c3782145ebeb33796032bec0654181b ;; \
      arm64) NINJA_URL=https://github.com/TravisWheelerLab/ninja/releases/download/v3.0.0/ninja-aarch64-unknown-linux-gnu.tar.gz; NINJA_SHA=e029e6160aaacad5bccfd55424d2b0decc0f4175f491cef25caefb035bd30308 ;; \
      *) exit 1 ;; \
    esac && \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/ninja.tar.gz "${NINJA_URL}" && \
    echo "${NINJA_SHA}  /tmp/ninja.tar.gz" | sha256sum -c - && \
    mkdir -p /opt/NINJA && \
    tar -xzf /tmp/ninja.tar.gz -C /opt/NINJA --strip-components=1 && \
    mv /opt/NINJA/ninja /opt/NINJA/Ninja && \
    chmod 0755 /opt/NINJA/Ninja && \
    rm -f /tmp/ninja.tar.gz

RUN case "${TARGETARCH}" in \
      amd64) UCSC_BASE=https://hgdownload.soe.ucsc.edu/admin/exe/linux.x86_64; UCSC_FA=a9c86c871969c50bfc50d3e2f2cfb0a38c87086afb72f7c03e45438dad70c3df; UCSC_INFO=944db91969f40ab5467005ac6c72c540a19ef353cd7540ffd75fd4acd57234ad; UCSC_TOFA=c6b61579c6104fbadbeb97264b674a2ac82619c0b95d721fb1eb79931afb1c25 ;; \
      arm64) UCSC_BASE=https://hgdownload.soe.ucsc.edu/admin/exe/linux.aarch64; UCSC_FA=c494fd10eeb8ad57aae5e9b1ddb17951f309b370e0acb31bdaaac1fc232a6d15; UCSC_INFO=5e6a3e24e2dea912e975b3c17f375b003bcf44a1acd534244e8a99099bb3aed7; UCSC_TOFA=9519ebd6cf8a89d3c8fb9aef75a75a9722cbc9cbf85277595c422b9618d7eead ;; \
      *) exit 1 ;; \
    esac && \
    mkdir -p /opt/ucsc_tools && \
    curl -fSL --connect-timeout 30 --max-time 300 --retry 3 -o /opt/ucsc_tools/faToTwoBit "${UCSC_BASE}/faToTwoBit" && \
    echo "${UCSC_FA}  /opt/ucsc_tools/faToTwoBit" | sha256sum -c - && \
    curl -fSL --connect-timeout 30 --max-time 300 --retry 3 -o /opt/ucsc_tools/twoBitInfo "${UCSC_BASE}/twoBitInfo" && \
    echo "${UCSC_INFO}  /opt/ucsc_tools/twoBitInfo" | sha256sum -c - && \
    curl -fSL --connect-timeout 30 --max-time 300 --retry 3 -o /opt/ucsc_tools/twoBitToFa "${UCSC_BASE}/twoBitToFa" && \
    echo "${UCSC_TOFA}  /opt/ucsc_tools/twoBitToFa" | sha256sum -c - && \
    chmod 0755 /opt/ucsc_tools/faToTwoBit /opt/ucsc_tools/twoBitInfo /opt/ucsc_tools/twoBitToFa

RUN case "${TARGETARCH}" in \
      amd64) \
        curl -fSL --connect-timeout 30 --max-time 900 --retry 3 -o /tmp/rmblast.tar.gz 'https://www.repeatmasker.org/rmblast/rmblast-2.17.1+-x64-linux.tar.gz' && \
        echo "9ddf0ffdc01f3dd7bf62bbcb01516757b1e732e54674e81d93a7c143157aa527  /tmp/rmblast.tar.gz" | sha256sum -c - && \
        mkdir -p /opt/rmblast && \
        tar -xzf /tmp/rmblast.tar.gz -C /opt/rmblast --strip-components=1 && \
        rm -f /tmp/rmblast.tar.gz ;; \
      arm64) \
        curl -fSL --connect-timeout 30 --max-time 900 --retry 3 -o /tmp/ncbi-blast.tar.gz 'https://ftp.ncbi.nlm.nih.gov/blast/executables/blast+/2.17.0/ncbi-blast-2.17.0+-src.tar.gz' && \
        echo "d7e50e70e60d6bbd2caa12fdee4fe297  /tmp/ncbi-blast.tar.gz" | md5sum -c - && \
        curl -fSL --connect-timeout 30 --max-time 300 --retry 3 -o /tmp/rmblast.patch.gz 'https://www.repeatmasker.org/rmblast/isb-2.17.1+-rmblast.patch.gz' && \
        echo "a6bd5f7957360d5882d4fe8e78528e285620bd09eec2cd5338f204444389cc23  /tmp/rmblast.patch.gz" | sha256sum -c - && \
        tar -xzf /tmp/ncbi-blast.tar.gz -C /tmp && \
        cd /tmp/ncbi-blast-2.17.0+-src && \
        gunzip -c /tmp/rmblast.patch.gz > /tmp/rmblast.patch && \
        patch -p1 < /tmp/rmblast.patch && \
        cd c++ && \
        ./configure --with-mt --without-debug --without-krb5 --without-openssl --with-projects=scripts/projects/rmblastn/project.lst --prefix=/opt/rmblast && \
        make -j$(nproc) && \
        make install && \
        rm -rf /tmp/ncbi-blast-2.17.0+-src /tmp/ncbi-blast.tar.gz /tmp/rmblast.patch /tmp/rmblast.patch.gz ;; \
      *) exit 1 ;; \
    esac

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/ram.tar.gz https://github.com/Dfam-consortium/RepeatAfterMe/archive/RepeatAfterMe_V0.0.7.tar.gz && \
    echo "8a4c96be6c0fcedf24ee28796fea3bffef022c7479d8f49fbd2f83e56d697f26  /tmp/ram.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/ram.tar.gz -C /tmp && \
    cd /tmp/RepeatAfterMe-RepeatAfterMe_V0.0.7 && \
    make && \
    make install INSTDIR=/opt/RepeatAfterMe && \
    rm -rf /tmp/RepeatAfterMe-RepeatAfterMe_V0.0.7 /tmp/ram.tar.gz

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/ltr.tar.gz https://github.com/oushujun/LTR_retriever/archive/v2.9.0.tar.gz && \
    echo "e2d94f6179c33990a77fa9fdcefb842c8481b4c30833c9c12cbbe54cb3fdda73  /tmp/ltr.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/ltr.tar.gz -C /tmp && \
    mv /tmp/LTR_retriever-2.9.0 /opt/LTR_retriever && \
    cd /opt/LTR_retriever && \
    sed -i \
      -e 's|^BLAST+=.*|BLAST+=/opt/rmblast/bin|' \
      -e 's|^RepeatMasker=.*|RepeatMasker=/opt/RepeatMasker|' \
      -e 's|^HMMER=.*|HMMER=/opt/hmmer/bin|' \
      -e 's|^CDHIT=.*|CDHIT=/opt/cd-hit|' \
      paths && \
    chmod 0755 /opt/LTR_retriever/LTR_retriever && \
    rm -f /tmp/ltr.tar.gz

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 -o /tmp/lockfile-simple.tar.gz https://cpan.metacpan.org/authors/id/S/SC/SCHWIGON/lockfile-simple/LockFile-Simple-0.208.tar.gz && \
    echo "45c77896b2a5a0a45f6202a6f813f437ff8b283f84a1c60d0c4f3730802af3a2  /tmp/lockfile-simple.tar.gz" | sha256sum -c - && \
    mkdir -p /tmp/lockfile-simple && \
    tar -xzf /tmp/lockfile-simple.tar.gz -C /tmp/lockfile-simple --strip-components=1 && \
    cd /tmp/lockfile-simple && \
    perl Makefile.PL INSTALL_BASE=/opt/perl5 && \
    make && \
    make install && \
    rm -rf /tmp/lockfile-simple /tmp/lockfile-simple.tar.gz

ENV PERL5LIB=/opt/perl5/lib/perl5

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/repeatmasker.tar.gz https://github.com/Dfam-consortium/RepeatMasker/archive/refs/tags/v4.2.6.tar.gz && \
    echo "05e1ac50a8918de9b7dea6a298ca08702d518ec399489e7ae32d6b10addec1cf  /tmp/repeatmasker.tar.gz" | sha256sum -c - && \
    mkdir -p /opt/RepeatMasker && \
    tar -xzf /tmp/repeatmasker.tar.gz -C /opt/RepeatMasker --strip-components=1 && \
    cd /opt/RepeatMasker && \
    perl configure -perlbin /usr/bin/perl -famdb_dir=/opt/FamDB-Dfam-4.0 -hmmer_dir=/opt/hmmer/bin -rmblast_dir=/opt/rmblast/bin -trf_prgm=/opt/trf/trf -default_search_engine=rmblast && \
    rm -f /tmp/repeatmasker.tar.gz

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 -o /tmp/repeatmodeler.tar.gz "https://github.com/Dfam-consortium/RepeatModeler/archive/refs/tags/${VERSION}.tar.gz" && \
    echo "da7d16c97458059fd12e4d7054ee7695ea3855b8660c450452875685086c5e2f  /tmp/repeatmodeler.tar.gz" | sha256sum -c - && \
    mkdir -p /opt/RepeatModeler && \
    tar -xzf /tmp/repeatmodeler.tar.gz -C /opt/RepeatModeler --strip-components=1 && \
    cd /opt/RepeatModeler && \
    perl configure -no_prompt \
      -perlbin /usr/bin/perl \
      -famdb_dir=/opt/FamDB-Dfam-4.0 \
      -cdhit_dir=/opt/cd-hit \
      -genometools_dir=/opt/genometools/bin \
      -ltr_retriever_dir=/opt/LTR_retriever \
      -mafft_dir=/opt/mafft/bin \
      -ninja_dir=/opt/NINJA \
      -recon_dir=/opt/RECON/bin \
      -repeatmasker_dir=/opt/RepeatMasker \
      -rmblast_dir=/opt/rmblast/bin \
      -rscout_dir=/opt/RepeatScout \
      -trf_dir=/opt/trf \
      -ucsctools_dir=/opt/ucsc_tools \
      -repeatafterme_dir=/opt/RepeatAfterMe/bin && \
    rm -f /tmp/repeatmodeler.tar.gz

FROM ${BASE}

ARG VERSION=2.0.9

RUN dnf install -y \
      perl \
      perl-File-Which perl-Text-Soundex perl-JSON perl-JSON-PP perl-URI perl-libwww-perl \
      perl-Devel-Size perl-DBI perl-GD perl-podlators perl-File-Temp perl-Digest-MD5 \
      perl-Text-Tabs+Wrap perl-Storable perl-Scalar-List-Utils perl-File-Path \
      perl-Getopt-Long perl-Data-Dumper perl-Time-HiRes perl-Archive-Tar \
      python3-h5py && \
    ln -sf /usr/lib64/libbz2.so.1 /usr/lib64/libbz2.so.1.0 && \
    ldconfig && \
    dnf clean all

COPY --from=builder /opt /opt

ENV PERL5LIB=/opt/perl5/lib/perl5
ENV PATH=/opt/RepeatModeler:/opt/RepeatModeler/util:/opt/RepeatMasker:/opt/RepeatMasker/util:/opt/FamDB-Dfam-4.0:/opt/rmblast/bin:/opt/hmmer/bin:/opt/cd-hit:/opt/RepeatScout:/opt/RECON/bin:/opt/NINJA:/opt/mafft/bin:/opt/genometools/bin:/opt/trf:/opt/ucsc_tools:/opt/RepeatAfterMe/bin:${PATH}
ENV REPEATMODELER_DIR=/opt/RepeatModeler
ENV BLAST_USAGE_REPORT=false

WORKDIR /workspace
USER root
CMD ["/bin/bash"]
