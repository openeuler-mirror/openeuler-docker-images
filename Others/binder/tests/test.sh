#!/bin/bash
# Functional test for binder (keybinder-3.0), built from source.
#
# The Dockerfile for 24.03-lts-sp4 downloads the upstream tarball
# (keybinder-3.0-v0.3.2), runs ./autogen.sh && ./configure && make install
# with the default autotools prefix, then sets
# ENV LD_LIBRARY_PATH=/usr/local/lib. So the artifacts land under /usr/local:
#   pc file    /usr/local/lib/pkgconfig/keybinder-3.0.pc
#   header     /usr/local/include/keybinder-3.0/keybinder.h
#   library    /usr/local/lib/libkeybinder-3.0.so*
# Because the pc file lives outside pkgconf's default search path, this test
# exports PKG_CONFIG_PATH so that "keybinder-3.0" resolves exactly as upstream
# installed it.
#
# Version evidence: the tag/contract version "3.0" is the keybinder-3.0 (GTK3)
# API line, whose released package versions are the 0.3.x series (the distro
# ships keybinder3-0.3.2). pkg-config --modversion keybinder-3.0 reports that
# package release version (0.3.2), so EXPECTED_VERSION=3.0 is matched against
# the 0.3.x release series while a concrete version is still compared exactly.
#
# Functional evidence: the image ships no X display / Xvfb, so the test
# compiles and links a probe against the installed header and library using the
# package's own pkg-config flags, then runs it. The probe calls the documented
# keybinder_get_current_event_time() (returns GDK_CURRENT_TIME when no event is
# being processed; upstream libkeybinder/bind.c) and references the public API
# symbols, proving the shared library loads and exports them.
#
# NOTE: keybinder_bind()/keybinder_unbind() need a live X11 display
# (keybinder_init opens XOpenDisplay and grabs keys via XKB); the image ships
# none, so this test intentionally does not call them. It is a load + public API
# presence + getter smoke test for the installed library, not a live hotkey
# grab test.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PKG_MODULE="keybinder-3.0"
PKG_CONFIG_PATH="/usr/local/lib/pkgconfig:/usr/local/lib64/pkgconfig${PKG_CONFIG_PATH:+:${PKG_CONFIG_PATH}}"
export PKG_CONFIG_PATH
WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out rc expected series

    if ! command -v pkg-config >/dev/null 2>&1; then
        printf 'FAIL: pkg-config tool not found in image\n'
        return 1
    fi

    out="$(pkg-config --modversion "${PKG_MODULE}" 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: pkg-config --modversion %s failed (rc=%s): %s\n' \
            "${PKG_MODULE}" "${rc}" "${out}" >&2
        return 1
    fi

    out="$(printf '%s' "${out}" | tr -d '[:space:]')"

    expected="${EXPECTED_VERSION}"
    series=""
    case "${expected}" in
        3.0) series="0.3" ;;
    esac

    if [ "${out}" = "${expected}" ]; then
        printf 'PASS: keybinder-3.0 package version is %s\n' "${out}"
        return 0
    fi

    if [ -n "${series}" ] && [[ "${out}" == "${series}".* ]]; then
        printf 'PASS: keybinder-3.0 package version is %s (release of the %s API line)\n' \
            "${out}" "${expected}"
        return 0
    fi

    printf 'FAIL: expected keybinder-3.0 version %s, got <%s>\n' \
        "${expected}" "${out}" >&2
    return 1
}

test_pkgconfig_metadata() {
    local incdir cflags libs

    if ! pkg-config --exists "${PKG_MODULE}" 2>/dev/null; then
        printf 'FAIL: pkg-config cannot resolve module %s with PKG_CONFIG_PATH=%s\n' \
            "${PKG_MODULE}" "${PKG_CONFIG_PATH}" >&2
        return 1
    fi

    incdir="$(pkg-config --variable=includedir "${PKG_MODULE}" 2>/dev/null)"
    cflags="$(pkg-config --cflags "${PKG_MODULE}" 2>/dev/null)"
    libs="$(pkg-config --libs "${PKG_MODULE}" 2>/dev/null)"

    if [[ "${libs}" != *"-lkeybinder-3.0"* ]]; then
        printf 'FAIL: pkg-config libs missing -lkeybinder-3.0: <%s>\n' "${libs}" >&2
        return 1
    fi

    if [ -n "${incdir}" ] && [[ "${cflags}" != *"-I${incdir}"* ]]; then
        printf 'FAIL: pkg-config cflags missing -I%s: <%s>\n' "${incdir}" "${cflags}" >&2
        return 1
    fi

    printf 'PASS: pkg-config %s exposes keybinder header and library flags\n' \
        "${PKG_MODULE}"
    return 0
}

test_installed_artifacts() {
    local incdir libdir hdr

    incdir="$(pkg-config --variable=includedir "${PKG_MODULE}" 2>/dev/null)"
    libdir="$(pkg-config --variable=libdir "${PKG_MODULE}" 2>/dev/null)"
    if [ -z "${incdir}" ] || [ -z "${libdir}" ]; then
        printf 'FAIL: cannot determine keybinder include/lib directory from pkg-config\n' >&2
        return 1
    fi

    # The upstream pc.in sets includedir=@includedir@/@PACKAGE@, so the header
    # normally sits directly under incdir; accept the nested layout too in case
    # a build puts it under a keybinder-3.0 subdirectory.
    hdr=""
    if [ -f "${incdir}/keybinder.h" ]; then
        hdr="${incdir}/keybinder.h"
    elif [ -f "${incdir}/keybinder-3.0/keybinder.h" ]; then
        hdr="${incdir}/keybinder-3.0/keybinder.h"
    else
        printf 'FAIL: keybinder header missing under %s (looked for keybinder.h and keybinder-3.0/keybinder.h)\n' \
            "${incdir}" >&2
        return 1
    fi

    if [ ! -f "${libdir}/pkgconfig/keybinder-3.0.pc" ]; then
        printf 'FAIL: pkg-config file missing: %s/pkgconfig/keybinder-3.0.pc\n' \
            "${libdir}" >&2
        return 1
    fi

    if [ ! -e "${libdir}/libkeybinder-3.0.so" ]; then
        printf 'FAIL: linker library missing: %s/libkeybinder-3.0.so\n' \
            "${libdir}" >&2
        return 1
    fi

    if ! ls "${libdir}"/libkeybinder-3.0.so.* >/dev/null 2>&1; then
        printf 'FAIL: versioned shared library missing: %s/libkeybinder-3.0.so.*\n' \
            "${libdir}" >&2
        return 1
    fi

    printf 'PASS: keybinder header (%s), pc file and shared library are installed\n' \
        "${hdr}"
    return 0
}

test_compile_and_run() {
    local src bin out rc libdir

    libdir="$(pkg-config --variable=libdir "${PKG_MODULE}" 2>/dev/null)"
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/binder-test.XXXXXX")" || {
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    }
    src="${WORKDIR}/probe.c"
    bin="${WORKDIR}/probe"

    cat > "${src}" <<'C_EOF'
#include <stdio.h>
#include <keybinder.h>

int main(void)
{
    guint32 ev;
    int missing = 0;

    if (keybinder_init == NULL) missing++;
    if (keybinder_bind == NULL) missing++;
    if (keybinder_bind_full == NULL) missing++;
    if (keybinder_unbind == NULL) missing++;
    if (keybinder_unbind_all == NULL) missing++;
    if (keybinder_supported == NULL) missing++;
    if (keybinder_set_use_cooked_accelerators == NULL) missing++;

    ev = keybinder_get_current_event_time();
    printf("keybinder_event_time=%u missing_symbols=%d\n", (unsigned)ev, missing);
    return 0;
}
C_EOF

    if ! gcc $(pkg-config --cflags "${PKG_MODULE}") "${src}" -o "${bin}" \
            $(pkg-config --libs "${PKG_MODULE}") 2>"${WORKDIR}/compile.log"; then
        printf 'FAIL: compile/link against keybinder-3.0 failed: %s\n' \
            "$(tr '\n' ' ' < "${WORKDIR}/compile.log" | cut -c1-300)" >&2
        return 1
    fi

    out="$(LD_LIBRARY_PATH="${libdir}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}" \
            "${bin}" 2>"${WORKDIR}/run.log")"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: keybinder probe exited %s: %s\n' "${rc}" \
            "$(tr '\n' ' ' < "${WORKDIR}/run.log" | cut -c1-300)" >&2
        return 1
    fi

    if [[ "${out}" =~ ^keybinder_event_time=[0-9]+\ missing_symbols=0$ ]]; then
        printf 'PASS: compiled keybinder probe linked, loaded and ran (%s)\n' "${out}"
        return 0
    fi

    printf 'FAIL: unexpected keybinder probe output: <%s>\n' "${out}" >&2
    return 1
}

main() {
    local failures=0 tool missing=""

    for tool in pkg-config gcc mktemp; do
        if ! command -v "${tool}" >/dev/null 2>&1; then
            missing="${missing}${missing:+ }${tool}"
        fi
    done
    if [ -n "${missing}" ]; then
        printf 'FATAL: required command(s) missing: %s\n' "${missing}" >&2
        return 1
    fi

    test_version            || failures=$((failures + 1))
    test_pkgconfig_metadata || failures=$((failures + 1))
    test_installed_artifacts || failures=$((failures + 1))
    test_compile_and_run    || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"
