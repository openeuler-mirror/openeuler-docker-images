#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

VERSION_FILE="/usr/local/share/re2/VERSION"
WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
        WORKDIR=""
    fi
}
trap cleanup EXIT

test_version_marker() {
    local actual
    if [ ! -f "${VERSION_FILE}" ]; then
        printf 'FAIL: version marker not found: %s\n' "${VERSION_FILE}" >&2
        return 1
    fi
    actual="$(cat "${VERSION_FILE}")"
    if [ "${actual}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi
    printf 'PASS: RE2 version marker: %s\n' "${actual}"
}

test_library_present() {
    local f found=""
    for f in /usr/local/lib64/libre2.so /usr/local/lib/libre2.so; do
        if [ -e "${f}" ]; then
            found="${f}"
            break
        fi
    done
    if [ -z "${found}" ]; then
        printf 'FAIL: libre2 shared library not found under /usr/local\n' >&2
        return 1
    fi
    if [ ! -f /usr/local/include/re2/re2.h ]; then
        printf 'FAIL: RE2 public header not found: /usr/local/include/re2/re2.h\n' >&2
        return 1
    fi
    printf 'PASS: RE2 shared library present: %s\n' "${found}"
}

test_pkgconfig() {
    local abi
    if ! command -v pkg-config >/dev/null 2>&1; then
        printf 'FAIL: pkg-config not found\n' >&2
        return 1
    fi
    if ! pkg-config --exists re2; then
        printf 'FAIL: pkg-config cannot resolve re2\n' >&2
        return 1
    fi
    abi="$(pkg-config --modversion re2)"
    if [ -z "${abi}" ]; then
        printf 'FAIL: pkg-config reports an empty re2 version\n' >&2
        return 1
    fi
    printf 'PASS: pkg-config resolves re2 (ABI version %s)\n' "${abi}"
}

test_compile_and_match() {
    local src bin out
    src="${WORKDIR}/match.cc"
    bin="${WORKDIR}/match"
    cat > "${src}" <<'EOF'
#include <cstdio>
#include <string>
#include "re2/re2.h"

int main() {
    std::string word;
    int number = 0;
    if (!RE2::FullMatch("ruby:1234", "(\\w+):(\\d+)", &word, &number)) {
        return 1;
    }
    if (word != "ruby" || number != 1234) {
        return 2;
    }
    if (!RE2::PartialMatch("hello world", "wor(ld)")) {
        return 3;
    }
    std::printf("%s %d\n", word.c_str(), number);
    return 0;
}
EOF
    if ! g++ -std=c++17 "${src}" $(pkg-config --cflags --libs re2) -o "${bin}" 2>"${WORKDIR}/compile.err"; then
        printf 'FAIL: compilation against RE2 failed: %s\n' "$(cat "${WORKDIR}/compile.err")" >&2
        return 1
    fi
    if ! out="$("${bin}" 2>&1)"; then
        printf 'FAIL: RE2 match probe exited non-zero: %s\n' "${out}" >&2
        return 1
    fi
    if [ "${out}" != "ruby 1234" ]; then
        printf 'FAIL: unexpected match output: %s\n' "${out}" >&2
        return 1
    fi
    printf 'PASS: RE2 FullMatch/PartialMatch data path: %s\n' "${out}"
}

main() {
    local failures=0
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/re2-test.XXXXXX")"

    test_version_marker || failures=$((failures + 1))
    test_library_present || failures=$((failures + 1))
    test_pkgconfig || failures=$((failures + 1))
    test_compile_and_match || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"
