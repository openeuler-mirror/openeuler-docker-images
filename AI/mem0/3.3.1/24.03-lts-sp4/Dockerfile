FROM openeuler/openeuler:24.03-lts-sp4
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG MEM0AI_VERSION=3.3.1
ARG PYMILVUS_VERSION=3.0.2
ARG FASTAPI_VERSION=0.162.0
ARG UVICORN_VERSION=0.54.0
ARG REQUESTS_VERSION=2.34.2

RUN dnf install -y python3 python3-pip && dnf clean all
RUN pip3 install --no-cache-dir \
      "mem0ai @ https://github.com/mem0ai/mem0/archive/refs/tags/ts-v${MEM0AI_VERSION}.tar.gz" \
      "pymilvus==${PYMILVUS_VERSION}" \
      "fastapi==${FASTAPI_VERSION}" \
      "uvicorn[standard]==${UVICORN_VERSION}" \
      "requests==${REQUESTS_VERSION}"

COPY app.py /app/app.py
EXPOSE 8888
CMD ["uvicorn","app:app","--host","0.0.0.0","--port","8888","--app-dir","/app"]
