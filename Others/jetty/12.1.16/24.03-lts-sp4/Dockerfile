ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=12.1.16
ARG MAVEN_VERSION=3.9.12

RUN dnf install -y tar gzip java-17-openjdk-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

WORKDIR /tmp/build

RUN set -e; \
    curl -fsSL https://repo1.maven.org/maven2/org/apache/maven/apache-maven/$MAVEN_VERSION/apache-maven-$MAVEN_VERSION-bin.tar.gz -o maven.tar.gz ; \
    tar -xzf maven.tar.gz ; \
    curl -fsSL https://codeload.github.com/jetty/jetty.project/tar.gz/refs/tags/jetty-$VERSION -o jetty-src.tar.gz ; \
    tar -xzf jetty-src.tar.gz ; \
    cd jetty.project-jetty-$VERSION ; \
    /tmp/build/apache-maven-$MAVEN_VERSION/bin/mvn -B -ntp -DskipTests -Dmaven.buildNumber.skip=true -Dmaven.javadoc.skip=true -Dcheckstyle.skip=true -Dspotbugs.skip=true -pl jetty-home -am package ; \
    cp jetty-home/target/jetty-home-$VERSION.tar.gz /tmp/build/jetty-home.tar.gz

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=12.1.16

RUN dnf install -y wget git java-17-openjdk shadow-utils \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

ENV JETTY_HOME /usr/local/jetty
ENV JETTY_BASE /var/lib/jetty
ENV TMPDIR /tmp/jetty
ENV PATH ${JETTY_HOME}/bin:$PATH

COPY --from=builder /tmp/build/jetty-home.tar.gz /tmp/jetty.tar.gz

RUN mkdir -p "$JETTY_HOME" $TMPDIR; \
	cd $JETTY_HOME ; \
	tar -xzf /tmp/jetty.tar.gz --strip-components=1 ; \
	sed -i '/jetty-logging/d' etc/jetty.conf ; \
	mkdir -p "$JETTY_BASE" ; \
	cd $JETTY_BASE ; \
	java -jar "$JETTY_HOME/start.jar" --create-startd --add-to-start="server,http,ext,resources,deployment-scanner,ee8-deploy,ee8-webapp" ; \
	groupadd -r jetty && useradd -r -g jetty jetty ; \
	chown -R jetty:jetty "$JETTY_HOME" "$JETTY_BASE" "$TMPDIR" ; \
	usermod -d $JETTY_BASE jetty ; \
	rm -rf /tmp/hsperfdata_root ; \
	rm -f /tmp/jetty.tar.gz ; \
	java -jar "$JETTY_HOME/start.jar" --list-config


WORKDIR $JETTY_BASE

COPY docker-entrypoint.sh generate-jetty-start.sh /

RUN chmod +x /docker-entrypoint.sh /generate-jetty-start.sh

USER jetty

EXPOSE 8080

ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["java","-jar","/usr/local/jetty/start.jar"]
