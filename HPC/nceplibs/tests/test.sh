#!/bin/bash
# KunpengTest: version-evidence=upstream
# NCEPLIBS is a CMake superproject that builds a collection of NCEP
# Fortran/C libraries (bacio, sigio, sfcio, w3nco, sp, g2, w3emc, ...)
# and installs them flat into /opt/nceplibs/<component>-<component-version>.
# The collection exposes no single binary or "--version" string, so the
# top-level release tag cannot be asserted from inside the image. The
# pipeline verifies EXPECTED_VERSION against the upstream
# NOAA-EMC/NCEPLIBS git tag and VERSION file.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PREFIX="/opt/nceplibs"
WORKDIR=""

cleanup() {
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

component_dir() {
    ls -d "${PREFIX}/${1}-"* 2>/dev/null | head -n 1
}

test_installed_libraries() {
    local name dir missing=""
    for name in bacio sigio sfcio w3nco sp; do
        dir="$(component_dir "${name}")"
        if [ -z "${dir}" ] || [ -z "$(ls -A "${dir}" 2>/dev/null)" ]; then
            missing="${missing}${missing:+ }${name}"
        fi
    done
    if [ -n "${missing}" ]; then
        printf 'FAIL: NCEPLIBS components not installed under %s: %s\n' \
            "${PREFIX}" "${missing}" >&2
        return 1
    fi
    printf 'PASS: core NCEPLIBS library components installed under %s\n' "${PREFIX}"
    return 0
}

test_bacio_roundtrip() {
    local bacio_dir bacio_lib src bin out rc

    if ! command -v gfortran >/dev/null 2>&1; then
        printf 'FAIL: gfortran not found in PATH\n' >&2
        return 1
    fi

    bacio_dir="$(component_dir bacio)"
    if [ -z "${bacio_dir}" ]; then
        printf 'FAIL: bacio install directory not found under %s\n' "${PREFIX}" >&2
        return 1
    fi

    bacio_lib="$(ls "${bacio_dir}"/lib/libbacio_4.a 2>/dev/null | head -n 1)"
    [ -z "${bacio_lib}" ] && bacio_lib="$(ls "${bacio_dir}"/lib64/libbacio_4.a 2>/dev/null | head -n 1)"
    if [ -z "${bacio_lib}" ]; then
        printf 'FAIL: libbacio_4.a not found under %s\n' "${bacio_dir}" >&2
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/nceplibs-test.XXXXXX")"
    src="${WORKDIR}/bacio_roundtrip.f90"
    bin="${WORKDIR}/bacio_roundtrip"

    cat > "${src}" <<'FORT_EOF'
program bacio_roundtrip
  implicit none
  integer, parameter :: n = 12
  integer :: lu, i, iret, kaw, kar
  character(len=1) :: wbuf(n), rbuf(n)

  do i = 1, n
    wbuf(i) = char(64 + i)
  end do

  lu = 11
  call baopenwt(lu, 'bacio_test.bin', iret)
  if (iret /= 0) stop 1
  call bawrite(lu, 0, n, kaw, wbuf)
  if (kaw /= n) stop 1
  call baclose(lu, iret)

  call baopenr(lu, 'bacio_test.bin', iret)
  if (iret /= 0) stop 1
  call baread(lu, 0, n, kar, rbuf)
  if (kar /= n) stop 1
  call baclose(lu, iret)

  if (any(rbuf /= wbuf)) stop 1
  print '(a)', 'BACIO_ROUNDTRIP_OK'
end program bacio_roundtrip
FORT_EOF

    if ! gfortran -o "${bin}" "${src}" "${bacio_lib}" \
            >"${WORKDIR}/compile.out" 2>"${WORKDIR}/compile.err"; then
        printf 'FAIL: compiling bacio test program against %s failed\n' "${bacio_lib}" >&2
        tail -n 30 "${WORKDIR}/compile.err" >&2
        return 1
    fi

    if out="$(cd "${WORKDIR}" && ./bacio_roundtrip 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bacio roundtrip program exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi

    if ! grep -q 'BACIO_ROUNDTRIP_OK' <<<"${out}"; then
        printf 'FAIL: bacio write/read roundtrip did not verify: %s\n' "${out}" >&2
        return 1
    fi

    printf 'PASS: bacio byte-addressable write/read roundtrip via gfortran\n'
    return 0
}

main() {
    local failures=0

    if ! test_installed_libraries; then
        failures=$((failures + 1))
    fi
    if ! test_bacio_roundtrip; then
        failures=$((failures + 1))
    fi

    if [ "${failures}" -ne 0 ]; then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
