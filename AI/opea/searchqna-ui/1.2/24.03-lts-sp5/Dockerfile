ARG BASE=openeuler/openeuler:24.03-lts-sp5
ARG VERSION=v1.2

FROM ${BASE} AS builder
ARG VERSION
ARG GENAIEXAMPLES_REPO=https://github.com/opea-project/GenAIExamples.git
RUN dnf install -y --setopt=install_weak_deps=False \
      git \
      nodejs-24.24.0 npm-11.21.3 && \
    dnf clean all
WORKDIR /home/user
RUN git clone --depth 1 -b ${VERSION} ${GENAIEXAMPLES_REPO} && \
    cp -r GenAIExamples/SearchQnA/ui/svelte /home/user/svelte && \
    rm -rf GenAIExamples
WORKDIR /home/user/svelte
RUN npm install && \
    npm install --no-save @sveltejs/kit@2.10.0 && \
    npm run build

FROM ${BASE}
RUN dnf install -y --setopt=install_weak_deps=False \
      nodejs-24.24.0 npm-11.21.3 && \
    dnf clean all
WORKDIR /home/user/svelte
COPY --from=builder /home/user/svelte /home/user/svelte
EXPOSE 5173
USER root
HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 CMD node -e "fetch('http://127.0.0.1:5173/').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
CMD ["npm", "run", "preview", "--", "--port", "5173", "--host", "0.0.0.0"]
