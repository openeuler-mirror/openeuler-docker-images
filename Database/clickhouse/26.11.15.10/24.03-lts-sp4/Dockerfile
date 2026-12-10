ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG BUILDARCH
ARG VERSION=26.11.15.10


WORKDIR /tmp
RUN yum install -y sudo shadow wget && \
    yum clean all

RUN printf '%s\n' \
    'import sys, struct' \
    'path = sys.argv[1]' \
    'with open(path, "rb") as f:' \
    '    head = f.read(64)' \
    'if head[:4] != b"\x7fELF" or head[4] != 2:' \
    '    print("not ELF64, skip"); sys.exit(0)' \
    'if struct.unpack_from("<H", head, 0x12)[0] != 183:' \
    '    print("not aarch64, skip"); sys.exit(0)' \
    'data = bytearray(open(path, "rb").read())' \
    'e_phoff = struct.unpack_from("<Q", data, 0x20)[0]' \
    'e_phentsize = struct.unpack_from("<H", data, 0x36)[0]' \
    'e_phnum = struct.unpack_from("<H", data, 0x38)[0]' \
    'ranges = []' \
    'for i in range(e_phnum):' \
    '    o = e_phoff + i * e_phentsize' \
    '    if struct.unpack_from("<I", data, o)[0] != 1: continue' \
    '    if not (struct.unpack_from("<I", data, o + 4)[0] & 1): continue' \
    '    off = struct.unpack_from("<Q", data, o + 8)[0]' \
    '    sz = struct.unpack_from("<Q", data, o + 32)[0]' \
    '    ranges.append((off, sz))' \
    'upper = {0: 0x08DFFC00, 1: 0x48DFFC00, 2: 0x88DFFC00, 3: 0xC8DFFC00}' \
    'pattern = {0x38BFC000, 0x78BFC000, 0xB8BFC000, 0xF8BFC000}' \
    'n = 0' \
    'for off, sz in ranges:' \
    '    start = (off + 3) & ~3' \
    '    for p in range(start, off + sz - 3, 4):' \
    '        w = struct.unpack_from("<I", data, p)[0]' \
    '        if (w & 0xFFFFFC00) in pattern:' \
    '            struct.pack_into("<I", data, p, upper[w >> 30] | (w & 0x3FF))' \
    '            n += 1' \
    'open(path, "wb").write(data)' \
    'print("patched", n, "ldapr instructions")' \
    > /tmp/patch_rcpc.py

RUN if [ "$TARGETARCH" = "amd64" ]; then \
        BUILDARCH="amd64"; \
    elif [ "$TARGETARCH" = "arm64" ]; then \
        BUILDARCH="arm64"; \
    fi; \
    curl -fSL -o clickhouse.tgz https://github.com/ClickHouse/ClickHouse/releases/download/v${VERSION}-stable/clickhouse-common-static-${VERSION}-${BUILDARCH}.tgz && \
    tar -xzf clickhouse.tgz -C /tmp && \
    python3 /tmp/patch_rcpc.py /tmp/clickhouse-common-static-${VERSION}/usr/bin/clickhouse && \
    /tmp/clickhouse-common-static-${VERSION}/usr/bin/clickhouse install --user clickhouse --group clickhouse && \
    if [ "$TARGETARCH" = "arm64" ]; then \
        printf '%s\n' '<clickhouse>' '    <skip_binary_checksum_checks>true</skip_binary_checksum_checks>' '</clickhouse>' > /etc/clickhouse-server/config.d/skip-binary-checksum.xml; \
    fi; \
    rm -rf /tmp/clickhouse-common-static-${VERSION} /tmp/clickhouse.tgz /tmp/patch_rcpc.py

COPY config.xml /etc/clickhouse-server/config.d/
COPY entrypoint.sh /entrypoint.sh
RUN chmod 755 /entrypoint.sh && \
    mkdir -p /docker-entrypoint-initdb.d

EXPOSE 9000 8123 9009

ENTRYPOINT ["/entrypoint.sh"]
