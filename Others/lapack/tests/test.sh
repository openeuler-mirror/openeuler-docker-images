#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

LIB_DIR="/usr/local/lib64"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
        WORK_DIR=""
    fi
}
trap cleanup EXIT

test_installed_version() {
    local lib resolved actual expected pc line version

    lib="${LIB_DIR}/liblapack.so"
    if [[ ! -e "${lib}" ]]; then
        printf 'FAIL: installed shared library not found: %s\n' "${lib}" >&2
        return 1
    fi

    if ! resolved="$(readlink -f "${lib}" 2>&1)"; then
        printf 'FAIL: cannot resolve %s: %s\n' "${lib}" "${resolved}" >&2
        return 1
    fi
    actual="${resolved##*/}"
    expected="liblapack.so.${EXPECTED_VERSION}"
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: shared library version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    pc="${LIB_DIR}/pkgconfig/lapack.pc"
    if [[ ! -r "${pc}" ]]; then
        printf 'FAIL: pkg-config metadata not readable: %s\n' "${pc}" >&2
        return 1
    fi

    version=""
    while IFS= read -r line; do
        case "${line}" in
            Version:*)
                version="${line#Version: }"
                break
                ;;
        esac
    done < "${pc}"

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: package metadata version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" >&2
        return 1
    fi

    printf 'PASS: installed library and pkg-config metadata report exact version: %s\n' \
        "${version}"
}

test_lapacke_dgesv() {
    local src bin build_output run_output rc

    if ! command -v gcc >/dev/null 2>&1; then
        printf 'FAIL: gcc not found in image\n' >&2
        return 1
    fi

    src="${WORK_DIR}/lapacke_dgesv_check.c"
    bin="${WORK_DIR}/lapacke_dgesv_check"

    cat > "${src}" <<'EOF'
#include <lapacke.h>
#include <math.h>
#include <stdio.h>

int main(void)
{
    const lapack_int n = 2;
    const lapack_int nrhs = 1;
    const lapack_int lda = 2;
    const lapack_int ldb = 1;
    lapack_int ipiv[2] = {0, 0};
    double a[4] = {4.0, 1.0, 1.0, 3.0};
    double b[2] = {1.0, 2.0};
    lapack_int info;
    const double tol = 1e-12;

    info = LAPACKE_dgesv(LAPACK_ROW_MAJOR, n, nrhs, a, lda, ipiv, b, ldb);
    if (info != 0) {
        fprintf(stderr, "LAPACKE_dgesv returned info=%d\n", (int)info);
        return 1;
    }
    if (fabs(b[0] - (1.0 / 11.0)) > tol ||
        fabs(b[1] - (7.0 / 11.0)) > tol) {
        fprintf(stderr, "unexpected solution: b0=%.17g b1=%.17g\n", b[0], b[1]);
        return 1;
    }
    printf("LAPACKE_dgesv solved expected system\n");
    return 0;
}
EOF

    if build_output="$(gcc -O2 -Wall -Wextra -o "${bin}" "${src}" \
        -I/usr/local/include -L"${LIB_DIR}" \
        -llapacke -llapack -lblas -lgfortran -lm 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: compiling LAPACKE_dgesv probe exited %s: %s\n' \
            "${rc}" "${build_output}" >&2
        return 1
    fi

    if run_output="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: LAPACKE_dgesv probe exited %s: %s\n' \
            "${rc}" "${run_output}" >&2
        return 1
    fi

    if [[ "${run_output}" != "LAPACKE_dgesv solved expected system" ]]; then
        printf 'FAIL: unexpected LAPACKE_dgesv probe output: %s\n' \
            "${run_output}" >&2
        return 1
    fi

    printf 'PASS: LAPACKE_dgesv solved 2x2 linear system with expected solution\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    fi

    if ! test_installed_version; then
        failures=$((failures + 1))
    fi
    if ! test_lapacke_dgesv; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
