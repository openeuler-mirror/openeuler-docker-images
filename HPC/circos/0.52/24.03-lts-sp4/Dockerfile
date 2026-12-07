ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=0.52
ARG CPANM_VERSION=1.7047

RUN dnf install -y \
      perl perl-devel perl-ExtUtils-MakeMaker \
      curl gcc make && \
    dnf clean all

RUN curl -fSL -o /usr/local/bin/cpanm https://raw.githubusercontent.com/miyagawa/cpanminus/${CPANM_VERSION}/cpanm && \
    chmod +x /usr/local/bin/cpanm

RUN cpanm --local-lib=/opt/perl5 --mirror https://mirrors.tuna.tsinghua.edu.cn/CPAN/ --notest SVG Math::Bezier Math::Round Math::VecStat Set::IntSpan Text::Format Statistics::Basic Statistics::Descriptive

RUN mkdir -p /opt/circos && \
    curl -fSL https://github.com/vigsterkr/circos/archive/refs/tags/${VERSION}.tar.gz | tar xz --strip-components=1 -C /opt/circos && \
    find /opt/circos/bin -type f -exec sed -i '1s|^#!/home/martink/bin/.*|#!/usr/bin/perl|' {} \;

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN dnf install -y \
      perl perl-Config-General perl-Font-TTF \
      perl-Params-Validate perl-Readonly perl-Clone \
      perl-Data-Dumper perl-Digest-MD5 perl-File-Temp \
      perl-Regexp-Common perl-GD \
      curl && \
    dnf clean all

COPY --from=builder /opt/perl5 /opt/perl5
COPY --from=builder /opt/circos /opt/circos

ENV PERL5LIB=/opt/perl5/lib/perl5

ENV PATH=/opt/circos/bin:$PATH

WORKDIR /data

CMD ["circos", "-help"]
