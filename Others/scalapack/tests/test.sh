#!/bin/bash
# KunpengTest functional test for scalapack (shared linear-algebra library + MPI).
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
# The version is asserted against the pkg-config metadata (scalapack.pc) that
# upstream CMake generates from `project(SCALAPACK VERSION ...)`, then a tiny
# Fortran program is compiled, linked against the installed libscalapack and
# run under mpirun to verify a real PDGEMM distributed matrix multiplication.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
SCALAPACK_LIB=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

resolve_bin() {
    local name="$1" p
    if p="$(command -v "${name}" 2>/dev/null)"; then
        printf '%s\n' "${p}"
        return 0
    fi
    for p in /usr/lib64/openmpi/bin /usr/lib/openmpi/bin \
             /usr/lib64/mpich/bin /usr/lib/mpich/bin \
             /usr/bin /bin /usr/local/bin; do
        if [ -x "${p}/${name}" ]; then
            printf '%s\n' "${p}/${name}"
            return 0
        fi
    done
    return 1
}

find_scalapack_lib() {
    local d
    for d in /usr/local/scalapack/lib64 /usr/local/scalapack/lib; do
        if [ -f "${d}/libscalapack.so" ] || [ -n "$(ls "${d}"/libscalapack.so* 2>/dev/null)" ]; then
            SCALAPACK_LIB="${d}"
            return 0
        fi
    done
    return 1
}

test_version() {
    local pc line ver
    pc=""
    for f in /usr/local/scalapack/lib64/pkgconfig/scalapack.pc \
             /usr/local/scalapack/lib/pkgconfig/scalapack.pc; do
        if [ -f "${f}" ]; then
            pc="${f}"
            break
        fi
    done
    if [ -z "${pc}" ]; then
        pc="$(ls /usr/local/scalapack/lib*/pkgconfig/scalapack.pc 2>/dev/null | head -n1 || true)"
    fi
    if [ -z "${pc}" ] || [ ! -f "${pc}" ]; then
        printf 'FAIL: scalapack.pc package metadata not found under /usr/local/scalapack\n'
        return 1
    fi
    ver=""
    while IFS= read -r line; do
        case "${line}" in
            Version:*)
                ver="${line#Version:}"
                ver="${ver#"${ver%%[![:space:]]*}"}"
                ver="${ver%"${ver##*[![:space:]]}"}"
                break
                ;;
        esac
    done < "${pc}"
    if [ -z "${ver}" ]; then
        printf 'FAIL: no Version field in %s\n' "${pc}"
        return 1
    fi
    if [ "${ver}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: scalapack package version exactly %s\n' "${ver}"
        return 0
    fi
    printf 'FAIL: expected version %s, but scalapack.pc reports %s\n' \
        "${EXPECTED_VERSION}" "${ver}"
    return 1
}

test_core_function() {
    local fc frun src exe out resline ok v
    fc="$(resolve_bin mpifort 2>/dev/null || resolve_bin mpif90 2>/dev/null || \
          resolve_bin mpif77 2>/dev/null || resolve_bin gfortran 2>/dev/null || true)"
    frun="$(resolve_bin mpirun 2>/dev/null || true)"
    if [ -z "${fc}" ]; then
        printf 'FATAL: no Fortran compiler (mpifort/mpif90/mpif77/gfortran) available\n'
        return 1
    fi
    if [ -z "${frun}" ]; then
        printf 'FATAL: mpirun not found\n'
        return 1
    fi
    find_scalapack_lib
    if [ -z "${SCALAPACK_LIB}" ]; then
        printf 'FAIL: libscalapack.so not found under /usr/local/scalapack\n'
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/scalapack-test.XXXXXX")" || {
        printf 'FAIL: could not create temporary directory\n'
        return 1
    }
    src="${WORKDIR}/probe.f90"
    exe="${WORKDIR}/probe"

    cat > "${src}" <<'EOF'
program scalapack_probe
  implicit none
  integer, parameter :: dlen = 9, blk = 1
  integer :: ictxt, iam, nprocs, nprow, npcol, myrow, mycol, info
  integer :: m, n, k
  double precision :: alpha, beta
  double precision :: a(2,2), b(2,2), c(2,2)
  integer :: desca(dlen), descb(dlen), descc(dlen)

  external :: blacs_pinfo, blacs_get, blacs_gridinit, blacs_gridinfo
  external :: descinit, pdgemm, blacs_gridexit, blacs_exit

  call blacs_pinfo(iam, nprocs)
  call blacs_get(-1, 0, ictxt)
  nprow = 1
  npcol = 1
  call blacs_gridinit(ictxt, 'Row-major', nprow, npcol)
  call blacs_gridinfo(ictxt, nprow, npcol, myrow, mycol)

  m = 2
  n = 2
  k = 2

  call descinit(desca, m, k, blk, blk, 0, 0, ictxt, 2, info)
  call descinit(descb, k, n, blk, blk, 0, 0, ictxt, 2, info)
  call descinit(descc, m, n, blk, blk, 0, 0, ictxt, 2, info)

  a(1,1) = 1.0d0
  a(2,1) = 3.0d0
  a(1,2) = 2.0d0
  a(2,2) = 4.0d0

  b(1,1) = 5.0d0
  b(2,1) = 6.0d0
  b(1,2) = 7.0d0
  b(2,2) = 8.0d0

  c = 0.0d0
  alpha = 1.0d0
  beta = 0.0d0

  call pdgemm('N', 'N', m, n, k, alpha, a, 1, 1, desca, &
              b, 1, 1, descb, beta, c, 1, 1, descc)

  write(*,'(A,4(1X,F10.1))') 'SCALAPACK_PROBE_RESULT', c(1,1), c(2,1), c(1,2), c(2,2)

  call blacs_gridexit(ictxt)
  call blacs_exit(0)
end program scalapack_probe
EOF

    if ! "${fc}" -o "${exe}" "${src}" -L"${SCALAPACK_LIB}" -lscalapack \
            > "${WORKDIR}/compile.log" 2>&1; then
        printf 'FAIL: compile/link of ScaLAPACK probe failed: %s\n' \
            "$(tr '\n' ' ' < "${WORKDIR}/compile.log" | cut -c1-300)"
        return 1
    fi

    export LD_LIBRARY_PATH="${SCALAPACK_LIB}:${LD_LIBRARY_PATH:-}"
    out="$("${frun}" --allow-run-as-root -np 1 "${exe}" 2>&1 || true)"

    resline="$(printf '%s\n' "${out}" | grep 'SCALAPACK_PROBE_RESULT' | head -n1 || true)"
    ok=1
    for v in 17.0 39.0 23.0 53.0; do
        case "${resline}" in
            *"${v}"*) : ;;
            *) ok=0 ;;
        esac
    done
    if [ "${ok}" -eq 1 ]; then
        printf 'PASS: ScaLAPACK PDGEMM (2x2 matrix product) returned the correct result\n'
        return 0
    fi
    printf 'FAIL: unexpected ScaLAPACK probe output: %s\n' \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

main() {
    local failures=0
    test_version       || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
