ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=0.5.10

RUN dnf install -y python3-pip ca-certificates git libstdc++ libgcc cairo && \
    dnf clean all

RUN pip install --no-cache-dir openviking==${VERSION}

ENV OPENVIKING_TREE_SITTER_CACHE_DIR=/root/.cache/tree-sitter-language-pack

RUN mkdir -p "${OPENVIKING_TREE_SITTER_CACHE_DIR}" && \
    python3 -c 'import os; from typing import get_args; from tree_sitter_language_pack import PackConfig, SupportedLanguage, configure, download_all, downloaded_languages; cache_dir = os.environ["OPENVIKING_TREE_SITTER_CACHE_DIR"]; configure(PackConfig(cache_dir=cache_dir)); download_all(); missing = sorted(set(get_args(SupportedLanguage)) - set(downloaded_languages())); assert not missing, f"tree-sitter parser preload incomplete; missing {len(missing)} languages: {missing[:20]}"'

WORKDIR /root

EXPOSE 1933

CMD ["openviking-server"]
