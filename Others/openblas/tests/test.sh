#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""
CC="gcc"

cleanup() {
    if [ -n "${WORK_DIR}" ] && [ -d "${WORK_DIR}" ]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local header="/usr/local/include/openblas_config.h"
    local ver=""
    if [ ! -f "${header}" ]; then
        printf 'FAIL: OpenBLAS header not found: %s\n' "${header}"
        return 1
    fi
    ver="$(sed -n 's/.*#define OPENBLAS_VERSION " OpenBLAS \([^"]*\) ".*/\1/p' "${header}" | head -n1)"
    if [ "${ver}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: expected OpenBLAS version <%s>, got <%s>\n' \
            "${EXPECTED_VERSION}" "${ver}"
        return 1
    fi
    printf 'PASS: exact OpenBLAS version: %s\n' "${ver}"
    return 0
}

test_cblas_dgemm() {
    local src bin out rc
    if ! command -v "${CC}" >/dev/null 2>&1; then
        printf 'FAIL: C compiler not found in image: %s\n' "${CC}"
        return 1
    fi
    src="${WORK_DIR}/dgemm.c"
    bin="${WORK_DIR}/dgemm_probe"
    cat > "${src}" <<'EOF'
#include <cblas.h>
#include <stdio.h>

int main(void)
{
    double A[6] = {1.0, 2.0, 1.0, -3.0, 4.0, -1.0};
    double B[6] = {1.0, 2.0, 1.0, -3.0, 4.0, -1.0};
    double C[9] = {0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5};
    const double expected[9] = {
        11.0, -9.0, 5.0,
        -9.0, 21.0, -1.0,
        5.0, -1.0, 3.0
    };
    int i;

    cblas_dgemm(CblasColMajor, CblasNoTrans, CblasTrans, 3, 3, 2,
                1.0, A, 3, B, 3, 2.0, C, 3);

    for (i = 0; i < 9; i++) {
        printf("%.6f ", C[i]);
    }
    printf("\n");

    for (i = 0; i < 9; i++) {
        double diff = C[i] - expected[i];
        if (diff > 1e-9 || diff < -1e-9) {
            fprintf(stderr, "FAIL: C[%d] mismatch: expected=%.6f actual=%.6f\n",
                    i, expected[i], C[i]);
            return 1;
        }
    }
    return 0;
}
EOF
    if ! "${CC}" "${src}" -O2 -I/usr/local/include -L/usr/local/lib \
        -Wl,-rpath,/usr/local/lib -lopenblas -lpthread -lgfortran \
        -o "${bin}"; then
        printf 'FAIL: failed to compile CBLAS probe\n'
        return 1
    fi
    out="$("${bin}" 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: CBLAS probe exited %s: %s\n' "${rc}" "${out}"
        return 1
    fi
    printf 'PASS: CBLAS dgemm data path: %s\n' "${out}"
    return 0
}

main() {
    local failures=0
    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/openblas-test.XXXXXX")"

    test_version || failures=$((failures + 1))
    test_cblas_dgemm || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"
