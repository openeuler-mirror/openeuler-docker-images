#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# CPS_public (Columbia Physics System) ships no executable and no runtime
# --version switch: the image installs a static C++ library. The semantic
# version therefore has no runtime source inside the container; the pipeline
# verifies it against the upstream git tag (v5_2_5) / commit and the built
# artifact, so this script does not self-certify a version from DOCKER_TAG.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# Installed by the Dockerfile:
#   cp cps.a /usr/local/lib/            -> /usr/local/lib/cps.a (not libcps.a)
#   cp -r ../CPS_public/cps_pp/include /usr/local/include/cps
# The configure step also leaves the generated config.h/conf.h in the build
# tree, which the public headers include; keep that include path.
CPS_LIB="/usr/local/lib/cps.a"
CPS_INC="/usr/local/include/cps"
CPS_CONF_DIR="/build/cps-build"
CXX="${CXX:-g++}"
COMPILE_LIMIT=120
RUN_LIMIT=30

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

run_bounded() {
    local limit="$1"
    shift
    local pid count=0 rc

    "$@" &
    pid=$!
    while kill -0 "${pid}" 2>/dev/null; do
        if [ "${count}" -ge "${limit}" ]; then
            kill "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null
            return 124
        fi
        sleep 1
        count=$((count + 1))
    done
    wait "${pid}"
    rc=$?
    return "${rc}"
}

test_install_layout() {
    local missing=""

    [ -f "${CPS_LIB}" ] || missing="${missing} ${CPS_LIB}"
    [ -d "${CPS_INC}" ] || missing="${missing} ${CPS_INC}"
    [ -f "${CPS_INC}/util/dense_matrix.h" ] || missing="${missing} ${CPS_INC}/util/dense_matrix.h"
    [ -f "${CPS_CONF_DIR}/config.h" ] || missing="${missing} ${CPS_CONF_DIR}/config.h"

    if [ -n "${missing}" ]; then
        printf 'FAIL: missing installed CPS artifact(s):%s\n' "${missing}"
        return 1
    fi

    printf 'PASS: CPS static library cps.a and public headers are installed\n'
    return 0
}

test_matrix_inversion() {
    local src bin rc summary cpp_marker
    local compile_out compile_err run_out run_err

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/cps-test.XXXXXX")" || {
        printf 'FAIL: unable to create temporary directory\n'
        return 1
    }

    src="${WORKDIR}/probe.cpp"
    bin="${WORKDIR}/probe"
    compile_out="${WORKDIR}/compile.out"
    compile_err="${WORKDIR}/compile.err"
    run_out="${WORKDIR}/run.out"
    run_err="${WORKDIR}/run.err"

    cat > "${src}" <<'CPP_EOF'
#include <config.h>
#include <util/dense_matrix.h>
#include <cmath>
#include <cstdio>

using namespace cps;

static void cmul(const double *a, const double *b, double *c)
{
    c[0] = a[0] * b[0] - a[1] * b[1];
    c[1] = a[0] * b[1] + a[1] * b[0];
}

/* Invert a Hermitian matrix through the CPS mat_inv() routine, then verify
 * independently that A * A^-1 equals the identity and report the deviation. */
static int check_inverse(int n, const double *a)
{
    double b[32];
    double err = -1.0;
    double maxdev = 0.0;
    int i, j, k;

    for (i = 0; i < 32; ++i)
        b[i] = 0.0;

    mat_inv(b, a, n, MAT_INV_ALG_LDL, &err);

    for (i = 0; i < n; ++i) {
        for (k = 0; k < n; ++k) {
            double sum_re = 0.0, sum_im = 0.0;
            double target_re = (i == k) ? 1.0 : 0.0;
            double dev;

            for (j = 0; j < n; ++j) {
                double p[2];
                cmul(&a[2 * (n * i + j)], &b[2 * (n * j + k)], p);
                sum_re += p[0];
                sum_im += p[1];
            }

            dev = std::fabs(sum_re - target_re) + std::fabs(sum_im);
            if (dev > maxdev)
                maxdev = dev;
        }
    }

    std::printf("n=%d err=%.6g maxdev=%.6g\n", n, err, maxdev);

    if (maxdev > 1e-7)
        return 1;
    if (err > 1e-7)
        return 1;
    return 0;
}

int main(void)
{
    /* 2x2 and 3x3 Hermitian positive-definite matrices, real/imag
     * interleaved row-major as IFloat[n][n][2]. */
    const double a2[8] = {
        2.0, 0.0, 1.0, 1.0,
        1.0, -1.0, 3.0, 0.0
    };
    const double a3[18] = {
        4.0, 0.0, 1.0, 1.0, 0.0, 0.0,
        1.0, -1.0, 5.0, 0.0, 0.0, 2.0,
        0.0, 0.0, 0.0, -2.0, 6.0, 0.0
    };

    int bad = 0;

    bad += check_inverse(2, a2);
    bad += check_inverse(3, a3);

    return (bad == 0) ? 0 : 1;
}
CPP_EOF

    run_bounded "${COMPILE_LIMIT}" \
        "${CXX}" -I"${CPS_INC}" -I"${CPS_CONF_DIR}" \
        "${src}" "${CPS_LIB}" -o "${bin}" \
        >"${compile_out}" 2>"${compile_err}"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: could not compile/link a program against the installed CPS library (exit %s)\n' "${rc}"
        if [ -s "${compile_err}" ]; then
            sed -n '1,20p' "${compile_err}" >&2
        fi
        return 1
    fi

    run_bounded "${RUN_LIMIT}" "${bin}" >"${run_out}" 2>"${run_err}"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: CPS mat_inv() self-check failed (exit %s)\n' "${rc}"
        if [ -s "${run_err}" ]; then
            sed -n '1,20p' "${run_err}" >&2
        fi
        if [ -s "${run_out}" ]; then
            sed -n '1,20p' "${run_out}" >&2
        fi
        return 1
    fi

    summary="$(tr '\n' ';' < "${run_out}")"
    cpp_marker="$(grep -c '^n=2 .*maxdev=' "${run_out}" 2>/dev/null || true)"
    if [ "${cpp_marker}" -lt 1 ]; then
        printf 'FAIL: CPS inversion self-check produced no result line\n'
        return 1
    fi

    printf 'PASS: compiled/linked against cps.a and verified mat_inv(A) * A = I (%s)\n' "${summary}"
    return 0
}

main() {
    local failures=0

    test_install_layout || failures=$((failures + 1))
    test_matrix_inversion || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
