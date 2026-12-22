#!/bin/bash
set -uo pipefail

# Functional test for the SIMDe header-only library image.
# The image installs SIMDe headers under /usr/local/include and a C compiler.
# We compile small C probes against the installed headers to verify the exact
# version exposed by the library and to exercise real SSE2 emulation paths.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

CC="gcc"
INCLUDE_DIR="/usr/local/include"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

compile_probe() {
    local src="$1" bin="$2" errfile="$3" rc

    if "${CC}" -I"${INCLUDE_DIR}" "${src}" -o "${bin}" 2>"${errfile}"; then
        return 0
    else
        rc=$?
        printf 'FAIL: compiling %s failed (exit %s): %s\n' \
            "$(basename "${src}")" "${rc}" "$(cat "${errfile}")" >&2
        return 1
    fi
}

test_version() {
    local src="${WORK_DIR}/version.c"
    local bin="${WORK_DIR}/version_probe"
    local errfile="${WORK_DIR}/version.err"
    local output rc

    if ! command -v "${CC}" >/dev/null 2>&1; then
        printf 'FAIL: C compiler not found: %s\n' "${CC}" >&2
        return 1
    fi

    cat > "${src}" <<'PROBE'
#include <stdio.h>
#include <simde/simde-common.h>

int main(void)
{
    printf("%d.%d.%d\n",
           SIMDE_VERSION_MAJOR,
           SIMDE_VERSION_MINOR,
           SIMDE_VERSION_MICRO);
    return 0;
}
PROBE

    if ! compile_probe "${src}" "${bin}" "${errfile}"; then
        return 1
    fi

    if output="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact SIMDe version %s\n' "${output}"
}

test_sse2_add_epi32() {
    local src="${WORK_DIR}/sse2_add.c"
    local bin="${WORK_DIR}/sse2_add_probe"
    local errfile="${WORK_DIR}/sse2_add.err"
    local output rc

    if ! command -v "${CC}" >/dev/null 2>&1; then
        printf 'FAIL: C compiler not found: %s\n' "${CC}" >&2
        return 1
    fi

    cat > "${src}" <<'PROBE'
#include <simde/x86/sse2.h>
#include <stdint.h>
#include <stdio.h>

int main(void)
{
    simde__m128i a = simde_mm_set1_epi32(1);
    simde__m128i b = simde_mm_set1_epi32(2);
    simde__m128i c = simde_mm_add_epi32(a, b);
    int32_t out[4] = { 0, 0, 0, 0 };

    simde_mm_storeu_si128((simde__m128i*) out, c);
    printf("%d %d %d %d\n", out[0], out[1], out[2], out[3]);
    return 0;
}
PROBE

    if ! compile_probe "${src}" "${bin}" "${errfile}"; then
        return 1
    fi

    if output="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sse2 add probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "3 3 3 3" ]]; then
        printf 'FAIL: SSE2 lane sum mismatch: expected=<3 3 3 3> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: SSE2 epi32 lane-wise addition produced %s\n' "${output}"
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"
    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        printf 'FAIL: unable to create temporary work directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_sse2_add_epi32; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
