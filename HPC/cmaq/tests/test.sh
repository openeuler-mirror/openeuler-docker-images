#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# The CMAQ image ships the upstream CMAQ source tree plus the Fortran, MPI,
# netCDF-fortran and I/O API build stack, but no prebuilt CCTM executable and
# no binary that reports a semantic version.  The checked-out source is pinned
# to an immutable upstream tag/commit recorded in /opt/cmaq/.git; this script
# verifies that provenance and lets the pipeline compare it with the upstream
# repository.  EXPECTED_VERSION is still required by the KunpengTest contract,
# but it is intentionally not used as a self-proving version string.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

CMAQ_SRC="${CMAQ_SRC:-/opt/cmaq}"
NETCDFF_PREFIX="${NETCDFF:-/usr/local/netcdf-fortran}"
IOAPI_PREFIX="${IOAPI:-/usr/local/ioapi}"

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Run a possibly blocking command in the background and enforce a wall-clock
# limit with a polling counter (the image does not guarantee an external
# `timeout` binary).
run_with_limit() {
    local limit="$1" out="$2" err="$3"
    shift 3
    "$@" >"${out}" 2>"${err}" &
    local pid=$!
    local waited=0
    while kill -0 "${pid}" 2>/dev/null; do
        if [ "${waited}" -ge "${limit}" ]; then
            kill -TERM "${pid}" 2>/dev/null
            sleep 1
            kill -KILL "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null
            return 124
        fi
        sleep 1
        waited=$((waited + 1))
    done
    wait "${pid}"
    return $?
}

# Level-2 provenance check: the source checkout must match the immutable
# upstream CMAQv tag commit recorded by git.  This is not a semantic version
# assertion; the pipeline compares the reported tag/commit with upstream.
test_source_provenance() {
    local head_file packed head_sha tag_sha tag_name ref sha name

    head_file="${CMAQ_SRC}/.git/HEAD"
    packed="${CMAQ_SRC}/.git/packed-refs"

    if [ ! -f "${head_file}" ]; then
        printf 'FAIL: CMAQ source provenance unavailable: %s missing\n' "${head_file}"
        return 1
    fi

    head_sha="$(tr -d '[:space:]' < "${head_file}")"
    if [ "${head_sha#ref: }" != "${head_sha}" ]; then
        ref="${head_sha#ref: }"
        if [ -f "${CMAQ_SRC}/.git/${ref}" ]; then
            head_sha="$(tr -d '[:space:]' < "${CMAQ_SRC}/.git/${ref}")"
        elif [ -f "${packed}" ]; then
            while read -r sha name; do
                if [ "${name}" = "${ref}" ]; then
                    head_sha="${sha}"
                    break
                fi
            done < "${packed}"
        fi
    fi

    if ! printf '%s\n' "${head_sha}" | grep -Eq '^[0-9a-f]{40}$'; then
        printf 'FAIL: CMAQ source HEAD is not a commit SHA: %s\n' "${head_sha}"
        return 1
    fi

    if [ ! -f "${packed}" ]; then
        printf 'FAIL: CMAQ source tag refs unavailable: %s missing\n' "${packed}"
        return 1
    fi

    tag_sha=""
    tag_name=""
    while read -r sha name; do
        case "${name}" in
            refs/tags/CMAQv*)
                tag_sha="${sha}"
                tag_name="${name#refs/tags/}"
                break
                ;;
        esac
    done < "${packed}"

    if [ -z "${tag_sha}" ]; then
        printf 'FAIL: no upstream CMAQv tag ref recorded in %s\n' "${packed}"
        return 1
    fi
    if [ "${head_sha}" != "${tag_sha}" ]; then
        printf 'FAIL: CMAQ HEAD %s does not match tag %s (%s)\n' \
            "${head_sha}" "${tag_name}" "${tag_sha}"
        return 1
    fi

    printf 'PASS: CMAQ source checkout matches upstream tag %s (commit %s)\n' \
        "${tag_name}" "${head_sha}"
}

test_cmaq_source_tree() {
    local missing="" p
    local required="CCTM/scripts/bldit_cctm.csh CCTM/src/MECHS PREP/mcip POST/combine UTIL/bldmake config_cmaq.csh"

    for p in ${required}; do
        if [ ! -e "${CMAQ_SRC}/${p}" ]; then
            missing="${missing} ${p}"
        fi
    done

    if [ -n "${missing}" ]; then
        printf 'FAIL: CMAQ source tree missing components:%s\n' "${missing}"
        return 1
    fi

    printf 'PASS: CMAQ source tree contains CCTM/PREP/POST/UTIL build components\n'
}

test_fortran_toolchain() {
    local src out err rc

    if ! command -v gfortran >/dev/null 2>&1; then
        printf 'FAIL: gfortran not found on PATH\n'
        return 1
    fi

    src="${WORKDIR}/hello.f90"
    out="${WORKDIR}/hello.out"
    err="${WORKDIR}/hello.err"

    cat > "${src}" <<'FORTRAN_EOF'
program hello
    implicit none
    write(*,'(A)') 'CMAQ_FORTRAN_OK'
end program hello
FORTRAN_EOF

    run_with_limit 120 "${WORKDIR}/hello.build.out" "${WORKDIR}/hello.build.err" \
        gfortran -o "${WORKDIR}/hello" "${src}"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: gfortran failed to build the Fortran test program (rc=%s)\n' "${rc}"
        return 1
    fi

    run_with_limit 30 "${out}" "${err}" "${WORKDIR}/hello"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: compiled Fortran test program exited %s\n' "${rc}"
        return 1
    fi

    if ! grep -qx 'CMAQ_FORTRAN_OK' "${out}"; then
        printf 'FAIL: compiled Fortran test program produced unexpected output\n'
        return 1
    fi

    printf 'PASS: gfortran compiled and ran a Fortran program\n'
}

test_netcdf_fortran_roundtrip() {
    local src out err rc ncf

    if [ ! -f "${NETCDFF_PREFIX}/include/netcdf.mod" ]; then
        printf 'FAIL: netCDF-fortran module not found under %s\n' "${NETCDFF_PREFIX}"
        return 1
    fi

    src="${WORKDIR}/nctest.f90"
    out="${WORKDIR}/nctest.out"
    err="${WORKDIR}/nctest.err"
    ncf="${WORKDIR}/roundtrip.nc"

    cat > "${src}" <<'FORTRAN_EOF'
program nctest
    use netcdf
    implicit none
    integer :: ncid, dimid, varid, status
    integer :: vals(3), got(3)
    character(len=512) :: fname

    call get_command_argument(1, fname)
    vals = (/ 11, 22, 33 /)

    status = nf90_create(trim(fname), nf90_clobber, ncid)
    if (status /= nf90_noerr) stop 'nf90_create failed'
    status = nf90_def_dim(ncid, 'n', 3, dimid)
    if (status /= nf90_noerr) stop 'nf90_def_dim failed'
    status = nf90_def_var(ncid, 'v', nf90_int, (/ dimid /), varid)
    if (status /= nf90_noerr) stop 'nf90_def_var failed'
    status = nf90_enddef(ncid)
    if (status /= nf90_noerr) stop 'nf90_enddef failed'
    status = nf90_put_var(ncid, varid, vals)
    if (status /= nf90_noerr) stop 'nf90_put_var failed'
    status = nf90_close(ncid)
    if (status /= nf90_noerr) stop 'nf90_close (write) failed'

    status = nf90_open(trim(fname), nf90_nowrite, ncid)
    if (status /= nf90_noerr) stop 'nf90_open failed'
    status = nf90_inq_varid(ncid, 'v', varid)
    if (status /= nf90_noerr) stop 'nf90_inq_varid failed'
    status = nf90_get_var(ncid, varid, got)
    if (status /= nf90_noerr) stop 'nf90_get_var failed'
    status = nf90_close(ncid)
    if (status /= nf90_noerr) stop 'nf90_close (read) failed'

    if (any(got /= vals)) stop 'netCDF roundtrip mismatch'
    write(*,'(A,3(I0,1X))') 'NC_OK ', got
end program nctest
FORTRAN_EOF

    run_with_limit 120 "${WORKDIR}/nctest.build.out" "${WORKDIR}/nctest.build.err" \
        gfortran -I"${NETCDFF_PREFIX}/include" -o "${WORKDIR}/nctest" "${src}" \
        -L"${NETCDFF_PREFIX}/lib" -lnetcdff -Wl,-rpath,"${NETCDFF_PREFIX}/lib"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: failed to compile the netCDF-fortran test program (rc=%s)\n' "${rc}"
        return 1
    fi

    run_with_limit 30 "${out}" "${err}" "${WORKDIR}/nctest" "${ncf}"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: netCDF-fortran roundtrip program exited %s\n' "${rc}"
        return 1
    fi

    if ! grep -Eq '^NC_OK[[:space:]]+11[[:space:]]+22[[:space:]]+33[[:space:]]*$' "${out}"; then
        printf 'FAIL: netCDF-fortran did not read back the written values\n'
        return 1
    fi
    if [ ! -s "${ncf}" ]; then
        printf 'FAIL: netCDF output file was not created\n'
        return 1
    fi

    printf 'PASS: netCDF-fortran wrote and read back a variable (11 22 33)\n'
}

test_ioapi_roundtrip() {
    local src out err rc

    if [ ! -f "${IOAPI_PREFIX}/lib/libioapi.a" ]; then
        printf 'FAIL: I/O API library not found under %s\n' "${IOAPI_PREFIX}"
        return 1
    fi

    src="${WORKDIR}/ioapi_roundtrip.f90"
    out="${WORKDIR}/ioapi.out"
    err="${WORKDIR}/ioapi.err"

    cat > "${src}" <<'FORTRAN_EOF'
program ioapi_roundtrip
    use M3UTILIO
    implicit none
    character(len=16), parameter :: PNAME = 'IOTEST'
    character(len=16), parameter :: FNAME = 'iotestfile'
    integer, parameter :: NCOLS = 3, NROWS = 2
    integer :: data(NCOLS,NROWS), got(NCOLS,NROWS)
    integer :: idum, r, c

    idum = INIT3()
    FTYPE3D = GRDDED3
    NVARS3D = 1
    NCOLS3D = NCOLS
    NROWS3D = NROWS
    NLAYS3D = 1
    NTHIK3D = 1
    GDTYP3D = LATGRD3
    P_ALP3D = 0.0D0
    P_BET3D = 0.0D0
    P_GAM3D = 0.0D0
    XCENT3D = 0.0D0
    YCENT3D = 0.0D0
    XORIG3D = -1.0D0
    YORIG3D = -1.0D0
    XCELL3D = 1.0D0
    YCELL3D = 1.0D0
    VNAME3D(1) = 'TESTVAR'
    UNITS3D(1) = 'none'
    VDESC3D(1) = 'test variable'
    VTYPE3D(1) = M3INT
    SDATE3D = 2020001
    STIME3D = 0
    TSTEP3D = 0
    FDESC3D(1) = 'ioapi roundtrip test'

    if (.not. OPEN3(FNAME, FSUNKN3, PNAME)) stop 'OPEN3 (create) failed'
    do r = 1, NROWS
        do c = 1, NCOLS
            data(c,r) = c + 10*r
        end do
    end do
    if (.not. WRITE3(FNAME, 'TESTVAR', SDATE3D, STIME3D, data)) stop 'WRITE3 failed'
    if (.not. CLOSE3(FNAME)) stop 'CLOSE3 (write) failed'

    if (.not. OPEN3(FNAME, FSREAD3, PNAME)) stop 'OPEN3 (read) failed'
    if (.not. READ3(FNAME, 'TESTVAR', -1, SDATE3D, STIME3D, got)) stop 'READ3 failed'
    if (.not. CLOSE3(FNAME)) stop 'CLOSE3 (read) failed'
    if (any(got /= data)) stop 'I/O API roundtrip mismatch'

    write(*,'(A,2(I0,1X))') 'IOAPI_OK ', got(1,1), got(NCOLS,NROWS)
end program ioapi_roundtrip
FORTRAN_EOF

    run_with_limit 120 "${WORKDIR}/ioapi.build.out" "${WORKDIR}/ioapi.build.err" \
        gfortran -I"${IOAPI_PREFIX}/include" -o "${WORKDIR}/ioapi_roundtrip" "${src}" \
        "${IOAPI_PREFIX}/lib/libioapi.a" -L"${NETCDFF_PREFIX}/lib" -lnetcdff \
        -Wl,-rpath,"${NETCDFF_PREFIX}/lib"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: failed to compile the I/O API test program (rc=%s)\n' "${rc}"
        return 1
    fi

    run_with_limit 60 "${out}" "${err}" \
        bash -c 'cd "$1" && exec "$2"' _ "${WORKDIR}" "${WORKDIR}/ioapi_roundtrip"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: I/O API roundtrip program exited %s\n' "${rc}"
        return 1
    fi

    if ! grep -Eq '^IOAPI_OK[[:space:]]+11[[:space:]]+23[[:space:]]*$' "${out}"; then
        printf 'FAIL: I/O API did not read back the written grid values\n'
        return 1
    fi

    printf 'PASS: I/O API wrote and read back a gridded variable (11 23)\n'
}

test_mpi_launcher() {
    local src out err rc

    if ! command -v mpirun >/dev/null 2>&1; then
        printf 'FAIL: mpirun not found on PATH\n'
        return 1
    fi

    src="${WORKDIR}/mpirank.f90"
    out="${WORKDIR}/mpi.out"
    err="${WORKDIR}/mpi.err"

    cat > "${src}" <<'FORTRAN_EOF'
program mpirank
    implicit none
    character(len=64) :: rank, size
    integer :: lr, ls

    call get_environment_variable('OMPI_COMM_WORLD_RANK', rank, length=lr)
    call get_environment_variable('OMPI_COMM_WORLD_SIZE', size, length=ls)
    write(*,'(A,A,A,A)') 'RANK=', trim(rank), ' SIZE=', trim(size)
end program mpirank
FORTRAN_EOF

    run_with_limit 120 "${WORKDIR}/mpi.build.out" "${WORKDIR}/mpi.build.err" \
        gfortran -o "${WORKDIR}/mpirank" "${src}"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: failed to compile the MPI rank test program (rc=%s)\n' "${rc}"
        return 1
    fi

    export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
    export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

    run_with_limit 120 "${out}" "${err}" \
        mpirun -np 2 "${WORKDIR}/mpirank"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: mpirun -np 2 exited %s\n' "${rc}"
        return 1
    fi

    if ! grep -qx 'RANK=0 SIZE=2' "${out}"; then
        printf 'FAIL: MPI rank 0 was not launched with world size 2\n'
        return 1
    fi
    if ! grep -qx 'RANK=1 SIZE=2' "${out}"; then
        printf 'FAIL: MPI rank 1 was not launched with world size 2\n'
        return 1
    fi

    printf 'PASS: mpirun launched 2 ranks (RANK=0/1, SIZE=2)\n'
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/cmaq-test.XXXXXX")"
    if [ -z "${WORKDIR}" ] || [ ! -d "${WORKDIR}" ]; then
        printf 'FATAL: unable to create a temporary working directory\n'
        return 1
    fi

    test_source_provenance       || failures=$((failures + 1))
    test_cmaq_source_tree        || failures=$((failures + 1))
    test_fortran_toolchain       || failures=$((failures + 1))
    test_netcdf_fortran_roundtrip || failures=$((failures + 1))
    test_ioapi_roundtrip         || failures=$((failures + 1))
    test_mpi_launcher            || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi

    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
