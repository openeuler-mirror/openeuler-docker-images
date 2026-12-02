ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=5.4.2.1
ARG TARBALL_SHA256=7119ef2db45c98abd816ba789aae82fdfd1a0b240bb40a88bac2d90933a346df

RUN dnf install -y \
    wget \
    gcc-c++ \
    boost-devel \
    cmake \
    pcre-devel \
    openssl-devel \
    python3 \
    ragel \
    sqlite-devel \
    libpcap-devel \
    make \
    patch \
    util-linux \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

WORKDIR /opt

RUN wget https://github.com/intel/hyperscan/archive/refs/tags/v${VERSION}.tar.gz \
    && echo "${TARBALL_SHA256}  v${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxvf v${VERSION}.tar.gz \
    && rm -f v${VERSION}.tar.gz

WORKDIR /opt/hyperscan-${VERSION}

COPY Fix-hyperscan-gcc10.patch /opt/hyperscan-${VERSION}/Fix-hyperscan-gcc10.patch
COPY hyperscan-aarch64-support.patch /opt/hyperscan-${VERSION}/hyperscan-aarch64-support.patch

RUN mv src/util/simd_utils.h src/util/simd_x86.h \
    && sed -i 's/SIMD_UTILS/SIMD_X86/' src/util/simd_x86.h \
    && sed -i 's/_mm_set_epi32/set32x4/' src/util/state_compress.c \
    && sed -i 's/_mm_set_epi64x/set64x2/' src/util/state_compress.c \
    && sed -i 's/_mm_srli_si128/rshiftbyte_m128/' src/util/state_compress.c

RUN patch -p1 < /opt/hyperscan-${VERSION}/hyperscan-aarch64-support.patch \
    && patch -p1 < /opt/hyperscan-${VERSION}/Fix-hyperscan-gcc10.patch

WORKDIR /opt/hyperscan-${VERSION}/build

RUN sed -i -e "/add_subdirectory(unit)/d" -e "/add_subdirectory(tools)/d" ../CMakeLists.txt \
    && cmake -DBUILD_SHARED_LIBS=ON -DBUILD_STATIC_AND_SHARED=OFF -DCMAKE_INSTALL_LIBDIR=lib .. \
    && make -j$(nproc) \
    && make install \
    && ldconfig

RUN cat > /tmp/hyperscan-smoke.c <<'EOF'
#include <hs.h>
#include <stdio.h>
#include <string.h>

static int on_match(unsigned int id, unsigned long long from,
                    unsigned long long to, unsigned int flags, void *ctx) {
    (void)id;
    (void)from;
    (void)to;
    (void)flags;
    *(int *)ctx = 1;
    return 0;
}

int main(void) {
    const char *pattern = "foo.*bar";
    const char *input = "some foo stuff and then bar finally";
    hs_database_t *database = NULL;
    hs_compile_error_t *compile_err = NULL;
    hs_scratch_t *scratch = NULL;
    int matched = 0;

    printf("Hyperscan version: %s\n", hs_version());

    if (hs_compile(pattern, HS_FLAG_DOTALL, HS_MODE_BLOCK, NULL, &database,
                   &compile_err) != HS_SUCCESS) {
        fprintf(stderr, "compile failed: %s\n",
                compile_err ? compile_err->message : "unknown error");
        if (compile_err) {
            hs_free_compile_error(compile_err);
        }
        return 1;
    }

    if (hs_alloc_scratch(database, &scratch) != HS_SUCCESS) {
        fprintf(stderr, "scratch allocation failed\n");
        hs_free_database(database);
        return 1;
    }

    if (hs_scan(database, input, (unsigned int)strlen(input), 0, scratch,
                on_match, &matched) != HS_SUCCESS) {
        fprintf(stderr, "scan failed\n");
        hs_free_scratch(scratch);
        hs_free_database(database);
        return 1;
    }

    hs_free_scratch(scratch);
    hs_free_database(database);

    if (!matched) {
        fprintf(stderr, "expected pattern match not found\n");
        return 1;
    }

    printf("Smoke test passed: pattern matched\n");
    return 0;
}
EOF

RUN gcc /tmp/hyperscan-smoke.c -o /usr/local/bin/hyperscan-smoke \
    -I/usr/local/include/hs -L/usr/local/lib -lhs -Wl,-rpath,/usr/local/lib \
    && rm -f /tmp/hyperscan-smoke.c \
    && hyperscan-smoke

CMD ["hyperscan-smoke"]
