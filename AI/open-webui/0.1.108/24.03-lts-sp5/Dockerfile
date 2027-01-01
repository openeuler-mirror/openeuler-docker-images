ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM ${BASE} AS builder

ARG VERSION=0.1.108

WORKDIR /root

RUN dnf install -y \
        git \
        nodejs && \
    dnf clean all

RUN git clone --depth 1 --branch v${VERSION} https://github.com/open-webui/open-webui.git

WORKDIR /root/open-webui

RUN npm config set registry https://registry.npmmirror.com/ && \
    npm install && \
    npm run build

FROM ${BASE}

WORKDIR /root

RUN dnf install -y \
        python3-pip \
        curl && \
    dnf clean all

COPY --from=builder /root/open-webui/backend /root/open-webui/backend
COPY --from=builder /root/open-webui/build /root/open-webui/build
COPY --from=builder /root/open-webui/package.json /root/open-webui/package.json
COPY --from=builder /root/open-webui/CHANGELOG.md /root/open-webui/CHANGELOG.md
COPY --from=builder /root/open-webui/LICENSE /root/open-webui/LICENSE

RUN pip install --no-cache-dir --retries 5 --timeout 120 \
      torch==2.2.1 \
      --extra-index-url https://download.pytorch.org/whl/cpu \
      -i https://mirrors.aliyun.com/pypi/simple/

RUN pip install --no-cache-dir --retries 5 --timeout 120 \
      fastapi==0.111.0 uvicorn[standard]==0.22.0 pydantic==2.9.2 python-multipart==0.0.9 \
      flask==3.0.2 flask-cors==4.0.0 python-socketio==5.11.1 python-jose==3.3.0 \
      passlib[bcrypt]==1.7.4 bcrypt==4.1.2 PyJWT[crypto]==2.8.0 \
      requests==2.31.0 aiohttp==3.9.3 httpx==0.27.2 click==8.1.7 \
      peewee==3.17.1 uuid==1.30 \
      litellm[proxy]==1.53.1 fastapi_sso==0.10.0 openai==1.54.0 tiktoken==0.8.0 \
      apscheduler==3.10.4 google-generativeai==0.4.1 \
      langchain==0.1.11 langchain-community==0.0.27 \
      chromadb==0.4.24 sentence-transformers==2.6.1 transformers==4.38.2 accelerate==0.27.2 \
      huggingface-hub==0.26.5 tokenizers==0.15.2 safetensors==0.4.2 numpy==1.26.4 \
      pypdf==3.17.4 docx2txt==0.8 unstructured==0.12.4 markdown==3.5.2 pypandoc==1.13 \
      pandas==2.2.1 openpyxl==3.1.2 pyxlsb==1.0.10 xlrd==2.0.1 \
      faster-whisper==1.0.3 av==12.3.0 \
      black==24.2.0 \
      -i https://mirrors.aliyun.com/pypi/simple/

RUN python3 -c "from sentence_transformers import SentenceTransformer; SentenceTransformer('all-MiniLM-L6-v2')"

HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
    CMD curl -fsS http://127.0.0.1:${PORT:-8080}/api/config | grep -q '"status":true' || exit 1

CMD ["/bin/bash", "-c", "/root/open-webui/backend/start.sh"]
