#!/bin/bash
set -o pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

LIB_DIR="/usr/local/lib"
INCLUDE_DIR="/usr/local/include"
LICENSE_FILE="/usr/local/share/licenses/libgcrypt/COPYING.LIB"
WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local actual

    if ! actual="$(pkg-config --modversion libgcrypt 2>&1)"; then
        fail "pkg-config --modversion libgcrypt failed: ${actual}"
        return 1
    fi

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        fail "libgcrypt version mismatch: expected=<${EXPECTED_VERSION}> actual=<${actual}>"
        return 1
    fi

    printf 'PASS: pkg-config reports libgcrypt %s\n' "${EXPECTED_VERSION}"
}

test_pkgconfig_flags() {
    local output token

    if ! output="$(pkg-config --cflags --libs libgcrypt 2>&1)"; then
        fail "pkg-config --cflags --libs libgcrypt failed: ${output}"
        return 1
    fi

    for token in "-I${INCLUDE_DIR}" "-L${LIB_DIR}" "-lgcrypt"; do
        if [[ " ${output} " != *" ${token} "* ]]; then
            fail "pkg-config flags missing <${token}>: <${output}>"
            return 1
        fi
    done

    printf 'PASS: pkg-config flags: %s\n' "${output}"
}

test_installed_artifacts() {
    if [[ ! -f "${INCLUDE_DIR}/gcrypt.h" ]]; then
        fail "expected header missing: ${INCLUDE_DIR}/gcrypt.h"
        return 1
    fi

    if [[ ! -f "${LICENSE_FILE}" ]]; then
        fail "license file missing: ${LICENSE_FILE}"
        return 1
    fi

    if ! ls "${LIB_DIR}"/libgcrypt.so* >/dev/null 2>&1; then
        fail "libgcrypt shared library missing under ${LIB_DIR}"
        return 1
    fi

    if ! ls "${LIB_DIR}"/libgpg-error.so* >/dev/null 2>&1; then
        fail "libgpg-error shared library missing under ${LIB_DIR}"
        return 1
    fi

    printf 'PASS: headers, libraries and license installed\n'
}

test_core_function() {
    local src="${WORKDIR}/gcrypt_check.c"
    local bin="${WORKDIR}/gcrypt_check"
    local output rc

    cat > "${src}" <<'EOF'
#include <stdio.h>
#include <gcrypt.h>

int main(void)
{
  const char *version = gcry_check_version(NULL);
  unsigned char digest[32];
  int i;

  if (version == NULL) {
    fprintf(stderr, "gcry_check_version failed\n");
    return 2;
  }

  gcry_md_hash_buffer(GCRY_MD_SHA256, digest, "abc", 3);

  printf("version=%s\n", version);
  printf("sha256=");
  for (i = 0; i < 32; i++) {
    printf("%02x", digest[i]);
  }
  printf("\n");
  return 0;
}
EOF

    if output="$(gcc $(pkg-config --cflags libgcrypt) "${src}" -o "${bin}" \
            $(pkg-config --libs libgcrypt) 2>&1)"; then
        :
    else
        rc=$?
        fail "C compile/link against libgcrypt failed (exit ${rc}): ${output}"
        return 1
    fi

    if output="$(LD_LIBRARY_PATH="${LIB_DIR}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}" "${bin}" 2>&1)"; then
        :
    else
        rc=$?
        fail "libgcrypt probe exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != *"version=${EXPECTED_VERSION}"* ]]; then
        fail "gcry_check_version mismatch: ${output}"
        return 1
    fi

    if [[ "${output}" != *"sha256=ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"* ]]; then
        fail "SHA-256 digest mismatch: ${output}"
        return 1
    fi

    printf 'PASS: libgcrypt runtime probe (%s)\n' "$(printf '%s' "${output}" | tr '\n' ' ')"
}

main() {
    local failures=0

    for tool in gcc pkg-config mktemp; do
        if ! command -v "${tool}" >/dev/null 2>&1; then
            fail "required runtime command not found: ${tool}"
            failures=$((failures + 1))
        fi
    done
    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    WORKDIR="$(mktemp -d /tmp/libgcrypt_test.XXXXXX)" || {
        fail "could not create temporary working directory"
        return 1
    }

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_pkgconfig_flags; then
        failures=$((failures + 1))
    fi
    if ! test_installed_artifacts; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
