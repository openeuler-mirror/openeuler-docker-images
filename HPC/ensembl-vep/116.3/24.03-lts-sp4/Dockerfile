ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=116.3

ENV PERL5LIB=/opt/vep:/opt/vep/ensembl-vep:/opt/vep/ensembl-vep/modules:/opt/vep/perl/lib/perl5 \
    PATH=/opt/vep/ensembl-vep:$PATH

RUN dnf install -y \
      gcc gcc-c++ make \
      perl perl-devel \
      perl-ExtUtils-MakeMaker perl-ExtUtils-CBuilder perl-ExtUtils-ParseXS \
      perl-Capture-Tiny \
      perl-Module-Build perl-Test-Exception perl-Test-Deep perl-Test-Warnings \
      curl unzip tar \
      zlib-devel bzip2-devel xz-devel openssl-devel libcurl-devel htslib-devel \
      perl-DBI perl-DBD-MySQL perl-DBD-SQLite \
      perl-JSON perl-Text-CSV perl-Archive-Zip \
      perl-List-MoreUtils perl-IO-Compress \
      perl-Config-IniFiles perl-URI perl-HTTP-Tiny \
      perl-libwww-perl perl-DB_File perl-IO-String && \
    dnf clean all

RUN mkdir -p /tmp/cpan && cd /tmp/cpan && \
    curl -fSL --connect-timeout 30 --retry 3 -o ExtUtils-CppGuess-0.271.tar.gz \
      https://cpan.metacpan.org/authors/id/E/ET/ETJ/ExtUtils-CppGuess-0.271.tar.gz && \
    echo "4727cfe7da6aba9cdcc6bb9f899843844d8cfbb127f2d763b194c345f243ba43  ExtUtils-CppGuess-0.271.tar.gz" | sha256sum -c - && \
    tar -xzf ExtUtils-CppGuess-0.271.tar.gz && \
    cd ExtUtils-CppGuess-0.271 && \
    perl Makefile.PL INSTALL_BASE=/opt/vep/perl && \
    make && make install && \
    cd /tmp/cpan && \
    curl -fSL --connect-timeout 30 --retry 3 -o Set-IntervalTree-0.12.tar.gz \
      https://cpan.metacpan.org/authors/id/S/SL/SLOYD/Set-IntervalTree-0.12.tar.gz && \
    echo "6fd4000e4022968e2ce5b83c07b189219ef1925ecb72977b52a6f7d76adbc349  Set-IntervalTree-0.12.tar.gz" | sha256sum -c - && \
    tar -xzf Set-IntervalTree-0.12.tar.gz && \
    cd Set-IntervalTree-0.12 && \
    perl Makefile.PL INSTALL_BASE=/opt/vep/perl && \
    make && make install && \
    cd /tmp/cpan && \
    curl -fSL --connect-timeout 30 --retry 3 -o PerlIO-gzip-0.20.tar.gz \
      https://cpan.metacpan.org/authors/id/N/NW/NWCLARK/PerlIO-gzip-0.20.tar.gz && \
    echo "4848679a3f201e3f3b0c5f6f9526e602af52923ffa471a2a3657db786bd3bdc5  PerlIO-gzip-0.20.tar.gz" | sha256sum -c - && \
    tar -xzf PerlIO-gzip-0.20.tar.gz && \
    cd PerlIO-gzip-0.20 && \
    perl Makefile.PL INSTALL_BASE=/opt/vep/perl && \
    make && make install && \
    cd /tmp/cpan && \
    curl -fSL --connect-timeout 30 --retry 3 -o Gzip-Faster-0.23.tar.gz \
      https://cpan.metacpan.org/authors/id/B/BK/BKB/Gzip-Faster-0.23.tar.gz && \
    echo "2290943f1c06f0238cd751cabb218eb6a1ed22a1bee8072c8123dbd98d4b686b  Gzip-Faster-0.23.tar.gz" | sha256sum -c - && \
    tar -xzf Gzip-Faster-0.23.tar.gz && \
    cd Gzip-Faster-0.23 && \
    perl Makefile.PL INSTALL_BASE=/opt/vep/perl && \
    make && make install && \
    rm -rf /tmp/cpan

RUN mkdir -p /tmp/htsroot && \
    ln -sfn /usr/include /tmp/htsroot/include && \
    ln -sfn /usr/lib64 /tmp/htsroot/lib && \
    mkdir -p /tmp/hts && cd /tmp/hts && \
    curl -fSL --connect-timeout 30 --retry 3 -o Bio-DB-HTS-3.01.tar.gz \
      https://cpan.metacpan.org/authors/id/A/AV/AVULLO/Bio-DB-HTS-3.01.tar.gz && \
    echo "12a6bc1f579513cac8b9167cce4e363655cc8eba26b7d9fe1170dfe95e044f42  Bio-DB-HTS-3.01.tar.gz" | sha256sum -c - && \
    tar -xzf Bio-DB-HTS-3.01.tar.gz && \
    cd Bio-DB-HTS-3.01 && \
    perl Build.PL --htslib /tmp/htsroot && \
    ./Build && \
    ./Build install --install_base /opt/vep/perl && \
    rm -rf /tmp/hts /tmp/htsroot

RUN mkdir -p /opt/vep/Bio /tmp/api && cd /tmp/api && \
    curl -fSL --connect-timeout 30 --retry 3 -o bioperl-live.zip \
      https://github.com/bioperl/bioperl-live/archive/release-1-6-924.zip && \
    unzip -q bioperl-live.zip && \
    cp -a bioperl-live-release-1-6-924/Bio/. /opt/vep/Bio/ && \
    curl -fSL --connect-timeout 30 --retry 3 -o ensembl.zip \
      https://github.com/Ensembl/ensembl/archive/0d852313c420a1d5128b6774635125ebbac03350.zip && \
    unzip -q ensembl.zip && \
    mkdir -p /opt/vep/Bio/EnsEMBL && \
    cp -a ensembl-0d852313c420a1d5128b6774635125ebbac03350/modules/Bio/EnsEMBL/. /opt/vep/Bio/EnsEMBL/ && \
    curl -fSL --connect-timeout 30 --retry 3 -o ensembl-variation.zip \
      https://github.com/Ensembl/ensembl-variation/archive/ba82991cb42253330e1cded8e42eccbf26ac439c.zip && \
    unzip -q ensembl-variation.zip && \
    cp -a ensembl-variation-ba82991cb42253330e1cded8e42eccbf26ac439c/modules/Bio/EnsEMBL/Variation /opt/vep/Bio/EnsEMBL/ && \
    curl -fSL --connect-timeout 30 --retry 3 -o ensembl-funcgen.zip \
      https://github.com/Ensembl/ensembl-funcgen/archive/90049ea7ee4d8ae3a6d298dca46d6c6ab20538c4.zip && \
    unzip -q ensembl-funcgen.zip && \
    cp -a ensembl-funcgen-90049ea7ee4d8ae3a6d298dca46d6c6ab20538c4/modules/Bio/EnsEMBL/Funcgen /opt/vep/Bio/EnsEMBL/ && \
    curl -fSL --connect-timeout 30 --retry 3 -o ensembl-compara.zip \
      https://github.com/Ensembl/ensembl-compara/archive/002f890a5647dfa0d63db9b31c747c033b362525.zip && \
    unzip -q ensembl-compara.zip && \
    cp -a ensembl-compara-002f890a5647dfa0d63db9b31c747c033b362525/modules/Bio/EnsEMBL/Compara /opt/vep/Bio/EnsEMBL/ && \
    curl -fSL --connect-timeout 30 --retry 3 -o ensembl-io.zip \
      https://github.com/Ensembl/ensembl-io/archive/6afb5dc27a5ae6881d75959153fbe6e9a4a7e788.zip && \
    unzip -q ensembl-io.zip && \
    cp -a ensembl-io-6afb5dc27a5ae6881d75959153fbe6e9a4a7e788/modules/Bio/EnsEMBL/IO /opt/vep/Bio/EnsEMBL/ && \
    cp -a ensembl-io-6afb5dc27a5ae6881d75959153fbe6e9a4a7e788/modules/Bio/EnsEMBL/Utils/. /opt/vep/Bio/EnsEMBL/Utils/ && \
    rm -rf /tmp/api

RUN mkdir -p /opt/vep/ensembl-vep && \
    curl -fSL --connect-timeout 30 --retry 3 -o /tmp/vep.tar.gz \
      https://github.com/Ensembl/ensembl-vep/archive/refs/tags/release/${VERSION}.tar.gz && \
    tar -zxf /tmp/vep.tar.gz --strip-components=1 -C /opt/vep/ensembl-vep && \
    rm -f /tmp/vep.tar.gz && \
    rm -rf /opt/vep/ensembl-vep/t && \
    mkdir -p /opt/vep/ensembl-vep/.version && \
    printf 'release 116\nsub 0d852313c420a1d5128b6774635125ebbac03350\n' > /opt/vep/ensembl-vep/.version/ensembl && \
    printf 'release 116\nsub ba82991cb42253330e1cded8e42eccbf26ac439c\n' > /opt/vep/ensembl-vep/.version/ensembl-variation && \
    printf 'release 116\nsub 90049ea7ee4d8ae3a6d298dca46d6c6ab20538c4\n' > /opt/vep/ensembl-vep/.version/ensembl-funcgen && \
    printf 'release 116\nsub 002f890a5647dfa0d63db9b31c747c033b362525\n' > /opt/vep/ensembl-vep/.version/ensembl-compara && \
    printf 'release 116\nsub 6afb5dc27a5ae6881d75959153fbe6e9a4a7e788\n' > /opt/vep/ensembl-vep/.version/ensembl-io && \
    vep --help > /dev/null

FROM ${BASE}

ARG VERSION=116.3

RUN dnf install -y \
      perl perl-libs \
      perl-DBI perl-DBD-MySQL perl-DBD-SQLite \
      perl-JSON perl-Text-CSV perl-Archive-Zip \
      perl-List-MoreUtils perl-IO-Compress \
      perl-Config-IniFiles perl-URI perl-HTTP-Tiny \
      perl-Capture-Tiny perl-libwww-perl \
      perl-DB_File perl-IO-String \
      htslib-tools && \
    dnf clean all

COPY --from=builder /opt/vep /opt/vep

ENV PERL5LIB=/opt/vep:/opt/vep/ensembl-vep:/opt/vep/ensembl-vep/modules:/opt/vep/perl/lib/perl5 \
    PATH=/opt/vep/ensembl-vep:$PATH

RUN mkdir -p /plugins /data

WORKDIR /data

USER root

CMD ["/bin/bash"]
