FROM openeuler/openeuler:24.03-lts-sp5 AS builder

ARG VERSION=2.1.20
ARG CLAUDE_INSTALL_SCRIPT="https://claude.ai/install.sh"
ARG OLLAMA_INSTALL_SCRIPT="https://ollama.com/install.sh"

ENV PATH=/root/.local/bin:$PATH

RUN dnf install -y \
      bash python3 \
      curl tar findutils \
      gzip zstd \
      gawk sed && \
    dnf clean all

RUN curl -fsSL --connect-timeout 30 --max-time 120 --retry 3 --retry-delay 5 "${CLAUDE_INSTALL_SCRIPT}" -o /tmp/claude-install.sh && \
    chmod +x /tmp/claude-install.sh && \
    /tmp/claude-install.sh "${VERSION}" && \
    rm -f /tmp/claude-install.sh

RUN curl -fsSL --connect-timeout 30 --max-time 120 --retry 3 --retry-delay 5 "${OLLAMA_INSTALL_SCRIPT}" -o /tmp/ollama-install.sh && \
    sh /tmp/ollama-install.sh && \
    rm -f /tmp/ollama-install.sh

FROM openeuler/openeuler:24.03-lts-sp5

ENV ANTHROPIC_AUTH_TOKEN=ollama \
    ANTHROPIC_BASE_URL=http://localhost:11434 \
    PATH=/root/.local/bin:$PATH

RUN dnf install -y \
      bash python3 python3-pip \
      curl tar findutils \
      zstd procps-ng && \
    dnf clean all

COPY --from=builder /root/.local /root/.local
COPY --from=builder /usr/local/bin/ollama /usr/local/bin/ollama
COPY --from=builder /usr/local/lib/ollama /usr/local/lib/ollama

WORKDIR /workspace

COPY entrypoint.sh /root/entrypoint.sh
RUN chmod +x /root/entrypoint.sh

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 CMD curl -fsS http://127.0.0.1:11434/api/version || exit 1

ENTRYPOINT ["/root/entrypoint.sh"]
CMD ["/bin/bash"]
