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

test_version() {
    local output rc

    if ! command -v geos-config >/dev/null 2>&1; then
        printf 'FAIL: geos-config not found in PATH\n' >&2
        return 1
    fi

    if output="$(geos-config --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: geos-config --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: geos-config reports exact version %s\n' "${output}"
}

test_geometry_area() {
    local cflags ldflags output rc

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    }

    cat > "${WORK_DIR}/geos_check.cpp" <<'EOF'
#include <cstdarg>
#include <cstdio>
#include <geos_c.h>

static void geos_msg_handler(const char* fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    vfprintf(stderr, fmt, ap);
    va_end(ap);
}

int main() {
    initGEOS(geos_msg_handler, geos_msg_handler);

    GEOSWKTReader* reader = GEOSWKTReader_create();
    if (reader == NULL) {
        fprintf(stderr, "failed to create WKT reader\n");
        finishGEOS();
        return 1;
    }

    GEOSGeometry* geom = GEOSWKTReader_read(
        reader, "POLYGON ((0 0, 4 0, 4 3, 0 3, 0 0))");
    if (geom == NULL) {
        fprintf(stderr, "failed to parse WKT polygon\n");
        GEOSWKTReader_destroy(reader);
        finishGEOS();
        return 2;
    }

    double area = -1.0;
    if (!GEOSArea(geom, &area)) {
        fprintf(stderr, "GEOSArea failed\n");
        GEOSGeom_destroy(geom);
        GEOSWKTReader_destroy(reader);
        finishGEOS();
        return 3;
    }

    printf("area=%.6f\n", area);

    GEOSGeom_destroy(geom);
    GEOSWKTReader_destroy(reader);
    finishGEOS();
    return 0;
}
EOF

    if cflags="$(geos-config --cflags 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: geos-config --cflags exited %s: %s\n' \
            "${rc}" "${cflags}" >&2
        return 1
    fi

    if ldflags="$(geos-config --ldflags 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: geos-config --ldflags exited %s: %s\n' \
            "${rc}" "${ldflags}" >&2
        return 1
    fi

    if ! command -v g++ >/dev/null 2>&1; then
        printf 'FAIL: g++ not found in PATH\n' >&2
        return 1
    fi

    if output="$(g++ -o "${WORK_DIR}/geos_check" "${WORK_DIR}/geos_check.cpp" \
        ${cflags} ${ldflags} -lgeos_c 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: compiling GEOS client failed (rc=%s): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${WORK_DIR}/geos_check" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: GEOS geometry check exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "area=12.000000" ]]; then
        printf 'FAIL: polygon area mismatch: expected=<%s> actual=<%s>\n' \
            "area=12.000000" "${output}" >&2
        return 1
    fi

    printf 'PASS: GEOS C API parsed WKT polygon and computed area=12.000000\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_geometry_area; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
