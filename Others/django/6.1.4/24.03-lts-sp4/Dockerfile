ARG BASE=openeuler/python:3.13.4-oe2403sp4

FROM ${BASE} AS builder

ARG VERSION=6.1.4
ARG PYTHON_VERSION=3.13.4
ARG DJANGO_SHA256=941282c664a01ab88c5d895c53ddcd30bb171df880a8f21cae526823ee6ce57b

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/django-${VERSION}-py3-none-any.whl \
      https://files.pythonhosted.org/packages/5e/fa/9d178231a76bcfbf70335e39dabdb7ab78ab31ed8b88592c2e984fc7f506/django-${VERSION}-py3-none-any.whl && \
    echo "${DJANGO_SHA256}  /tmp/django-${VERSION}-py3-none-any.whl" | sha256sum -c - && \
    pip install --no-cache-dir --root=/opt/django-root \
      --prefix=/usr/local/python${PYTHON_VERSION} \
      /tmp/django-${VERSION}-py3-none-any.whl && \
    rm -f /tmp/django-${VERSION}-py3-none-any.whl

FROM ${BASE}

ARG VERSION=6.1.4

COPY --from=builder /opt/django-root/usr/local/python3.13.4/ /usr/local/python3.13.4/

RUN python3 -c "import django; assert django.get_version() == '${VERSION}', django.get_version()"

WORKDIR /workspace

USER root

CMD ["django-admin", "--version"]
