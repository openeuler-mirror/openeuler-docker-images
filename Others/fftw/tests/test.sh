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

compile_program() {
    local src="$1" out="$2" err="$3"
    gcc -O2 -I/usr/local/include -L/usr/local/lib -L/usr/local/lib64 \
        "${src}" -o "${out}" -lfftw3 -lm 2>"${err}"
}

test_compiler_and_headers() {
    if ! command -v gcc >/dev/null 2>&1; then
        printf 'FAIL: gcc not found in PATH\n' >&2
        return 1
    fi
    if [[ ! -f /usr/local/include/fftw3.h ]]; then
        printf 'FAIL: fftw3.h not installed at /usr/local/include/fftw3.h\n' >&2
        return 1
    fi
    printf 'PASS: gcc and fftw3.h available\n'
}

test_version() {
    local src out err output rc version

    WORK_DIR="$(mktemp -d)"
    src="${WORK_DIR}/version_test.c"
    out="${WORK_DIR}/version_test"
    err="${WORK_DIR}/version_compile.err"

    cat > "${src}" <<'CEOF'
#include <stdio.h>
#include <fftw3.h>

int main(void) {
    printf("%s\n", fftw_version);
    return 0;
}
CEOF

    if ! compile_program "${src}" "${out}" "${err}"; then
        printf 'FAIL: could not compile fftw_version test:\n' >&2
        cat "${err}" >&2
        return 1
    fi

    if output="$("${out}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version test binary exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != fftw-* ]]; then
        printf 'FAIL: unexpected fftw_version output: <%s>\n' "${output}" >&2
        return 1
    fi
    version="${output#fftw-}"
    version="${version%%-*}"
    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> raw=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact FFTW version: %s\n' "${version}"
}

test_dft_roundtrip() {
    local src out err output rc

    src="${WORK_DIR}/dft_test.c"
    out="${WORK_DIR}/dft_test"
    err="${WORK_DIR}/dft_compile.err"

    cat > "${src}" <<'CEOF'
#include <stdio.h>
#include <math.h>
#include <fftw3.h>

static int close_enough(double a, double b) {
    return fabs(a - b) < 1e-9;
}

int main(void) {
    const int n = 4;
    const double expected_re[4] = {10.0, -2.0, -2.0, -2.0};
    const double expected_im[4] = {0.0, 2.0, 0.0, -2.0};
    const double input_re[4] = {1.0, 2.0, 3.0, 4.0};
    fftw_complex *in = fftw_alloc_complex(n);
    fftw_complex *out = fftw_alloc_complex(n);
    fftw_plan forward, backward;
    int i;

    if (!in || !out) {
        fprintf(stderr, "allocation failed\n");
        return 1;
    }
    for (i = 0; i < n; i++) {
        in[i][0] = input_re[i];
        in[i][1] = 0.0;
    }

    forward = fftw_plan_dft_1d(n, in, out, FFTW_FORWARD, FFTW_ESTIMATE);
    if (!forward) {
        fprintf(stderr, "forward plan creation failed\n");
        return 1;
    }
    fftw_execute(forward);
    for (i = 0; i < n; i++) {
        if (!close_enough(out[i][0], expected_re[i]) ||
            !close_enough(out[i][1], expected_im[i])) {
            fprintf(stderr, "DFT mismatch at %d: got (%f,%f) expected (%f,%f)\n",
                    i, out[i][0], out[i][1], expected_re[i], expected_im[i]);
            return 1;
        }
    }
    fftw_destroy_plan(forward);

    backward = fftw_plan_dft_1d(n, out, in, FFTW_BACKWARD, FFTW_ESTIMATE);
    if (!backward) {
        fprintf(stderr, "backward plan creation failed\n");
        return 1;
    }
    fftw_execute(backward);
    for (i = 0; i < n; i++) {
        if (!close_enough(in[i][0] / n, input_re[i]) ||
            !close_enough(in[i][1] / n, 0.0)) {
            fprintf(stderr, "inverse DFT mismatch at %d: got (%f,%f)\n",
                    i, in[i][0] / n, in[i][1] / n);
            return 1;
        }
    }
    fftw_destroy_plan(backward);
    fftw_free(in);
    fftw_free(out);
    printf("FFTW_DFT_OK\n");
    return 0;
}
CEOF

    if ! compile_program "${src}" "${out}" "${err}"; then
        printf 'FAIL: could not compile DFT test:\n' >&2
        cat "${err}" >&2
        return 1
    fi

    if output="$("${out}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: DFT test binary exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "FFTW_DFT_OK" ]]; then
        printf 'FAIL: unexpected DFT test output: <%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: 1D complex DFT forward/inverse values verified\n'
}

test_wisdom_write_read() {
    local src out err output rc wisdom_file

    src="${WORK_DIR}/wisdom_test.c"
    out="${WORK_DIR}/wisdom_test"
    err="${WORK_DIR}/wisdom_compile.err"
    wisdom_file="${WORK_DIR}/fftw_wisdom.dat"

    cat > "${src}" <<'CEOF'
#include <stdio.h>
#include <stdlib.h>
#include <fftw3.h>

int main(int argc, char **argv) {
    const int n = 8;
    const char *path;
    fftw_complex *in, *out;
    fftw_plan p;
    int exported, imported;

    if (argc != 2) {
        fprintf(stderr, "usage: %s <wisdom-file>\n", argv[0]);
        return 2;
    }
    path = argv[1];
    in = fftw_alloc_complex(n);
    out = fftw_alloc_complex(n);
    if (!in || !out) {
        fprintf(stderr, "allocation failed\n");
        return 1;
    }
    p = fftw_plan_dft_1d(n, in, out, FFTW_FORWARD, FFTW_MEASURE);
    if (!p) {
        fprintf(stderr, "plan creation failed\n");
        return 1;
    }
    exported = fftw_export_wisdom_to_filename(path);
    if (!exported) {
        fprintf(stderr, "fftw_export_wisdom_to_filename returned failure\n");
        return 1;
    }
    fftw_destroy_plan(p);
    fftw_forget_wisdom();
    imported = fftw_import_wisdom_from_filename(path);
    if (!imported) {
        fprintf(stderr, "fftw_import_wisdom_from_filename returned failure\n");
        return 1;
    }
    fftw_free(in);
    fftw_free(out);
    printf("FFTW_WISDOM_OK\n");
    return 0;
}
CEOF

    if ! compile_program "${src}" "${out}" "${err}"; then
        printf 'FAIL: could not compile wisdom test:\n' >&2
        cat "${err}" >&2
        return 1
    fi

    if output="$("${out}" "${wisdom_file}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: wisdom test binary exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "FFTW_WISDOM_OK" ]]; then
        printf 'FAIL: unexpected wisdom test output: <%s>\n' "${output}" >&2
        return 1
    fi
    if [[ ! -s "${wisdom_file}" ]]; then
        printf 'FAIL: exported wisdom file missing or empty: %s\n' "${wisdom_file}" >&2
        return 1
    fi

    printf 'PASS: wisdom exported and re-imported from file\n'
}

main() {
    local failures=0

    if ! test_compiler_and_headers; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_dft_roundtrip; then
        failures=$((failures + 1))
    fi
    if ! test_wisdom_write_read; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
