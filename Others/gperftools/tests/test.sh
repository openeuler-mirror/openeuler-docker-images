#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

require_tool() {
    local tool="$1"
    if ! command -v "${tool}" >/dev/null 2>&1; then
        printf 'FAIL: required runtime tool not found: %s\n' "${tool}" >&2
        return 1
    fi
}

test_pkgconfig_version() {
    local lib output rc

    require_tool pkg-config || return 1

    for lib in libtcmalloc libprofiler; do
        if output="$(pkg-config --modversion "${lib}" 2>&1)"; then
            :
        else
            rc=$?
            printf 'FAIL: pkg-config --modversion %s exited %s: %s\n' \
                "${lib}" "${rc}" "${output}" >&2
            return 1
        fi

        if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
            printf 'FAIL: %s version mismatch: expected=<%s> actual=<%s>\n' \
                "${lib}" "${EXPECTED_VERSION}" "${output}" >&2
            return 1
        fi
    done

    printf 'PASS: exact pkg-config version %s for libtcmalloc and libprofiler\n' \
        "${EXPECTED_VERSION}"
}

test_tcmalloc_runtime() {
    local src="${WORK_DIR}/tcmalloc_probe.c"
    local bin="${WORK_DIR}/tcmalloc_probe"
    local flags output rc

    require_tool gcc || return 1
    require_tool pkg-config || return 1

    cat > "${src}" <<'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <gperftools/tcmalloc.h>
#include <gperftools/malloc_extension_c.h>

int main(int argc, char **argv)
{
    int major = 0, minor = 0;
    const char *patch = NULL;
    const char *version = NULL;
    char expected[128];
    size_t before = 0, after = 0;
    size_t size = 4 * 1024 * 1024;
    size_t i;
    unsigned char *p = NULL;
    unsigned char *q = NULL;

    if (argc != 2) {
        fprintf(stderr, "usage: %s EXPECTED_VERSION\n", argv[0]);
        return 2;
    }

    version = tc_version(&major, &minor, &patch);
    if (version == NULL) {
        printf("tc_version returned NULL\n");
        return 10;
    }
    printf("tc_version=%s\n", version);
    snprintf(expected, sizeof(expected), "gperftools %s", argv[1]);
    if (strcmp(version, expected) != 0) {
        printf("version_mismatch expected=<%s> actual=<%s>\n", expected, version);
        return 11;
    }

    if (!MallocExtension_GetNumericProperty("generic.current_allocated_bytes", &before)) {
        printf("failed to read generic.current_allocated_bytes before allocation\n");
        return 12;
    }

    p = (unsigned char *)tc_malloc(size);
    if (p == NULL) {
        printf("tc_malloc returned NULL\n");
        return 13;
    }
    if (tc_malloc_size(p) < size) {
        printf("tc_malloc_size=%zu is smaller than requested=%zu\n", tc_malloc_size(p), size);
        return 14;
    }
    for (i = 0; i < size; i += 4096) {
        p[i] = (unsigned char)((i / 4096) + 7);
    }
    for (i = 0; i < size; i += 4096) {
        if (p[i] != (unsigned char)((i / 4096) + 7)) {
            printf("pattern readback mismatch at offset %zu\n", i);
            return 15;
        }
    }
    if (!MallocExtension_GetNumericProperty("generic.current_allocated_bytes", &after)) {
        printf("failed to read generic.current_allocated_bytes after allocation\n");
        return 16;
    }
    printf("before=%zu after=%zu\n", before, after);
    if (after < before + (size / 2)) {
        printf("allocated bytes did not grow as expected: before=%zu after=%zu\n", before, after);
        return 17;
    }
    if (MallocExtension_GetOwnership(p) != MallocExtension_kOwned) {
        printf("tc_malloc pointer ownership is not MallocExtension_kOwned\n");
        return 18;
    }
    tc_free(p);

    q = (unsigned char *)malloc(1024 * 1024);
    if (q == NULL) {
        printf("malloc returned NULL\n");
        return 19;
    }
    memset(q, 0x5a, 1024 * 1024);
    if (q[12345] != 0x5a) {
        printf("malloc readback mismatch\n");
        return 20;
    }
    if (MallocExtension_GetOwnership(q) != MallocExtension_kOwned) {
        printf("malloc pointer is not owned by tcmalloc\n");
        return 21;
    }
    printf("malloc_size=%zu\n", tc_malloc_size(q));
    free(q);

    printf("OK\n");
    return 0;
}
EOF

    if flags="$(pkg-config --cflags --libs libtcmalloc 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config flags for libtcmalloc exited %s: %s\n' \
            "${rc}" "${flags}" >&2
        return 1
    fi

    if output="$(gcc "${src}" ${flags} -o "${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: compiling tcmalloc probe exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${bin}" "${EXPECTED_VERSION}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: tcmalloc probe exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"tc_version=gperftools ${EXPECTED_VERSION}"* ]]; then
        printf 'FAIL: tcmalloc probe reported unexpected version: %s\n' "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *"OK"* ]]; then
        printf 'FAIL: tcmalloc probe did not report OK: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: tcmalloc tc_version, malloc/free interposition, ownership and stats data path\n'
}

test_cpu_profiler() {
    local src="${WORK_DIR}/profiler_probe.c"
    local bin="${WORK_DIR}/profiler_probe"
    local profile="${WORK_DIR}/cpu.prof"
    local flags output rc

    require_tool gcc || return 1
    require_tool pkg-config || return 1

    cat > "${src}" <<'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <gperftools/profiler.h>

int main(int argc, char **argv)
{
    const char *path = NULL;
    volatile unsigned long long acc = 0;
    unsigned long long i;
    FILE *f = NULL;
    long size = 0;

    if (argc != 2) {
        fprintf(stderr, "usage: %s PROFILE_PATH\n", argv[0]);
        return 2;
    }
    path = argv[1];

    if (!ProfilerStart(path)) {
        printf("ProfilerStart failed for %s\n", path);
        return 10;
    }
    for (i = 0; i < 150000000ULL; ++i) {
        acc += i * 2654435761ULL;
    }
    ProfilerStop();

    f = fopen(path, "rb");
    if (f == NULL) {
        printf("profile file was not created: %s\n", path);
        return 11;
    }
    if (fseek(f, 0, SEEK_END) != 0) {
        fclose(f);
        printf("failed to seek profile file\n");
        return 12;
    }
    size = ftell(f);
    fclose(f);
    printf("profile_bytes=%ld\n", size);
    if (size <= 0) {
        printf("profile file is empty: %ld\n", size);
        return 13;
    }
    printf("OK acc=%llu\n", acc);
    return 0;
}
EOF

    if flags="$(pkg-config --cflags --libs libprofiler 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config flags for libprofiler exited %s: %s\n' \
            "${rc}" "${flags}" >&2
        return 1
    fi

    if output="$(gcc "${src}" ${flags} -o "${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: compiling profiler probe exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${bin}" "${profile}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: profiler probe exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"profile_bytes="* || "${output}" != *"OK"* ]]; then
        printf 'FAIL: profiler probe reported unexpected result: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: CPU profiler started, sampled busy loop and wrote a non-empty profile\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }

    if ! test_pkgconfig_version; then
        failures=$((failures + 1))
    fi
    if ! test_tcmalloc_runtime; then
        failures=$((failures + 1))
    fi
    if ! test_cpu_profiler; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
