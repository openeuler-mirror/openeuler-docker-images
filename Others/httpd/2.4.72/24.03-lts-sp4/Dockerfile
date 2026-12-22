ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.4.72
ENV HTTPD_PREFIX /usr/local/apache2
WORKDIR ${HTTPD_PREFIX}

RUN yum install -y autoconf make gcc apr apr-devel apr-util-devel pcre-devel curl && \
    [ "${VERSION}" = "2.4.72" ] && \
    curl -fSL --output httpd.tar.gz https://archive.apache.org/dist/httpd/httpd-${VERSION}.tar.gz && \
    echo "4eafe4aeb1066a1b070c50752524be8ab2a4fad82958148035bc0d05fcce1eb9 *httpd.tar.gz" | sha256sum -c - && \
    mkdir -p /src/httpd && tar -zvxf httpd.tar.gz -C /src/httpd --strip-components=1 && \
	rm -f httpd.tar.gz && yum clean all

RUN cd /src/httpd && \
    ./configure --prefix=/usr/local/apache2 && \
	make && \
	make install && \
    rm -rf /src/httpd

RUN groupadd -r www-data && useradd -r --create-home -g www-data www-data && \
    mkdir -p /var/www/html && \
    mv -f $HTTPD_PREFIX/htdocs/index.html /var/www/html/ && \
    sed -ri \
		-e 's!^(\s*CustomLog)\s+\S+!\1 /proc/self/fd/1!g' \
		-e 's!^(\s*ErrorLog)\s+\S+!\1 /proc/self/fd/2!g' \
		-e 's!^(\s*TransferLog)\s+\S+!\1 /proc/self/fd/1!g' \
		-e 's!^(\s*User)\s+daemon\s*$!\1 www-data!g' \
		-e 's!^(\s*Group)\s+daemon\s*$!\1 www-data!g' \
		"$HTTPD_PREFIX/conf/httpd.conf" \
		"$HTTPD_PREFIX/conf/extra/httpd-ssl.conf" && \
    sed -ri -e 's!^(\s*DocumentRoot)\s+\S+!\1 "/var/www/html"!g' \
		"$HTTPD_PREFIX/conf/httpd.conf" && \
    sed -i '/^DocumentRoot/a\
<Directory "/var/www/html"> \n \
    Options Indexes FollowSymLinks \n \
    AllowOverride none \n \
    Require all granted \n \
</Directory>' "$HTTPD_PREFIX/conf/httpd.conf" && \
    ln -s $HTTPD_PREFIX/bin/httpd /usr/bin/httpd

STOPSIGNAL SIGWINCH
COPY httpd-foreground /usr/local/bin
RUN chmod +x /usr/local/bin/httpd-foreground
EXPOSE 80
CMD ["httpd-foreground"]
