#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# MILC runs as an MPI program (MPP=ON) and refuses to run as root unless these
# are set; the Dockerfile sets them, this keeps the test independent of launch.
export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

# MILC_HOME is the source-checkout directory set by the Dockerfile; the git
# metadata there is the authoritative version source (see repo short_tag.sh,
# which is `git rev-parse --short HEAD`).
MILC_HOME="${MILC_HOME:-/opt/milc_qcd}"
MILC_BIN="su3_rhmd_hisq"
MPIRUN_BIN="mpirun"

WORKDIR=""
cleanup() {
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

test_version() {
    local out

    if ! command -v git >/dev/null 2>&1; then
        printf 'FAIL: git not available; cannot read MILC source version\n' >&2
        return 1
    fi
    if [ ! -d "${MILC_HOME}/.git" ]; then
        printf 'FAIL: MILC git metadata not found at %s/.git\n' "${MILC_HOME}" >&2
        return 1
    fi

    out="$(git -C "${MILC_HOME}" rev-parse --short=7 HEAD 2>/dev/null || true)"
    if [ "${out}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: MILC source commit %s matches expected version\n' "${out}"
        return 0
    fi
    printf 'FAIL: expected MILC source commit <%s>, got <%s>\n' \
        "${EXPECTED_VERSION}" "${out}" >&2
    return 1
}

test_run() {
    local rc out_file err_file test_dir

    if ! command -v "${MPIRUN_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: %s not found in PATH\n' "${MPIRUN_BIN}" >&2
        return 1
    fi
    if ! command -v "${MILC_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: %s not found in PATH\n' "${MILC_BIN}" >&2
        return 1
    fi

    # MILC's own regression input (ks_imp_rhmc/test/su3_rhmd_hisq.1.sample-in)
    # references its rational-function file and ../../binary_samples lattice by
    # relative path, so it must be executed from the source test directory.
    test_dir="${MILC_HOME}/ks_imp_rhmc/test"
    if [ ! -f "${test_dir}/su3_rhmd_hisq.1.sample-in" ]; then
        printf 'FAIL: bundled sample input missing: %s\n' \
            "${test_dir}/su3_rhmd_hisq.1.sample-in" >&2
        return 1
    fi

    WORKDIR="$(mktemp -d)"
    out_file="${WORKDIR}/run.out"
    err_file="${WORKDIR}/run.err"

    if ( cd "${test_dir}" && \
         "${MPIRUN_BIN}" -np 1 "${MILC_BIN}" \
             < su3_rhmd_hisq.1.sample-in > "${out_file}" 2> "${err_file}" ); then
        :
    else
        rc=$?
        printf 'FAIL: %s -np 1 %s exited %s\n' \
            "${MPIRUN_BIN}" "${MILC_BIN}" "${rc}" >&2
        tail -n 8 "${err_file}" >&2 || true
        return 1
    fi

    if ! grep -q "MIMD version" "${out_file}"; then
        printf 'FAIL: MILC version banner not found in run output\n' >&2
        return 1
    fi
    if ! grep -q "WARMUPS COMPLETED" "${out_file}"; then
        printf 'FAIL: "WARMUPS COMPLETED" not found in run output\n' >&2
        return 1
    fi
    if ! grep -q "RUNNING COMPLETED" "${out_file}"; then
        printf 'FAIL: "RUNNING COMPLETED" not found in run output\n' >&2
        return 1
    fi

    printf 'PASS: su3_rhmd_hisq RHMD trajectory completed (version banner, warmup, running)\n'
    return 0
}

main() {
    local failures=0

    test_version || failures=$((failures + 1))
    test_run || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"