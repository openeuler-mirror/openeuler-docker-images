#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""
PKG_CONFIG_BIN=""

if command -v pkg-config >/dev/null 2>&1; then
    PKG_CONFIG_BIN="pkg-config"
elif command -v pkgconf >/dev/null 2>&1; then
    PKG_CONFIG_BIN="pkgconf"
fi

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

compile_program() {
    local source_file="$1"
    local output_bin="$2"
    local cflags libs rc

    if ! command -v gcc >/dev/null 2>&1; then
        printf 'FAIL: gcc not found in runtime image\n' >&2
        return 1
    fi
    if [[ -z "${PKG_CONFIG_BIN}" ]]; then
        printf 'FAIL: neither pkg-config nor pkgconf found in runtime image\n' >&2
        return 1
    fi

    if cflags="$("${PKG_CONFIG_BIN}" --cflags mpfr 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --cflags mpfr exited %s: %s\n' \
            "${PKG_CONFIG_BIN}" "${rc}" "${cflags}" >&2
        return 1
    fi

    if libs="$("${PKG_CONFIG_BIN}" --libs mpfr 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --libs mpfr exited %s: %s\n' \
            "${PKG_CONFIG_BIN}" "${rc}" "${libs}" >&2
        return 1
    fi

    if ! gcc ${cflags} "${source_file}" -o "${output_bin}" ${libs}; then
        printf 'FAIL: compiling %s against MPFR failed (cflags=<%s> libs=<%s>)\n' \
            "${source_file}" "${cflags}" "${libs}" >&2
        return 1
    fi
}

test_version() {
    local output rc

    if [[ -z "${PKG_CONFIG_BIN}" ]]; then
        printf 'FAIL: neither pkg-config nor pkgconf found in runtime image\n' >&2
        return 1
    fi

    if output="$("${PKG_CONFIG_BIN}" --modversion mpfr 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --modversion mpfr exited %s: %s\n' \
            "${PKG_CONFIG_BIN}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: pkg-config version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact pkg-config version: %s\n' "${output}"
}

test_runtime_version() {
    local source_file="${WORK_DIR}/version_check.c"
    local binary="${WORK_DIR}/version_check"
    local output rc

    cat > "${source_file}" <<'EOF'
#include <stdio.h>
#include <mpfr.h>

int main(void)
{
    printf("%s\n", mpfr_get_version());
    return 0;
}
EOF

    if ! compile_program "${source_file}" "${binary}"; then
        return 1
    fi

    if output="$("${binary}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version_check exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: runtime mpfr_get_version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact runtime mpfr_get_version: %s\n' "${output}"
}

test_core_computation() {
    local source_file="${WORK_DIR}/mpfr_core.c"
    local binary="${WORK_DIR}/mpfr_core"
    local output rc
    local expected

    cat > "${source_file}" <<'EOF'
#include <stdio.h>
#include <mpfr.h>

int main(void)
{
    mpfr_t b, c;

    mpfr_init2(b, 256);
    mpfr_init2(c, 256);

    mpfr_sqrt_ui(b, 2, MPFR_RNDN);
    mpfr_const_pi(c, MPFR_RNDN);
    mpfr_printf("sqrt2=%.50Rf\n", b);
    mpfr_printf("pi=%.50Rf\n", c);

    mpfr_clear(b);
    mpfr_clear(c);
    return 0;
}
EOF

    if ! compile_program "${source_file}" "${binary}"; then
        return 1
    fi

    if output="$("${binary}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: mpfr_core exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected=$'sqrt2=1.41421356237309504880168872420969807856967187537695\npi=3.14159265358979323846264338327950288419716939937511'

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: MPFR computation mismatch:\nexpected=<%s>\nactual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: MPFR sqrt and pi computations match expected values\n'
}

main() {
    local failures=0

    export LC_ALL=C
    WORK_DIR="$(mktemp -d)"

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_runtime_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_computation; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
