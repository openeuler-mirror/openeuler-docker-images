#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# NWChem is built with USE_MPI=y and the runtime stage installs openmpi.
# On openEuler the MPI launchers live under /usr/lib64/openmpi/bin.
export PATH="/usr/lib64/openmpi/bin:${PATH}"
export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"
export OMPI_MCA_btl_vader_single_copy_mechanism="${OMPI_MCA_btl_vader_single_copy_mechanism:-none}"

BINARY="nwchem"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

write_h2o_input() {
    local target="$1"

    cat > "${target}" <<'NWCHEM_INPUT'
echo
start h2o-dat

memory global 40 mb stack 23 mb heap 5 mb

geometry units au
 O 0       0        0
 H 0       1.430   -1.107
 H 0      -1.430   -1.107
end

basis
  O library 6-31g*
  H library 6-31g*
end

scf
 rohf
 singlet
end

task scf gradient
NWCHEM_INPUT
}

check_scf_output() {
    local label="$1"
    local out="$2"

    if ! grep -q "Northwest Computational Chemistry Package (NWChem)" "${out}"; then
        printf 'FAIL: %s: NWChem banner not found in output\n' "${label}" >&2
        tail -40 "${out}" >&2
        return 1
    fi

    if ! grep -Eq 'Total SCF energy =[[:space:]]+-7[5-6]\.[0-9]+' "${out}"; then
        printf 'FAIL: %s: expected converged water SCF energy around -75 hartree\n' "${label}" >&2
        grep -n "Total SCF energy" "${out}" >&2
        tail -40 "${out}" >&2
        return 1
    fi

    if ! grep -q "Total times  cpu:" "${out}"; then
        printf 'FAIL: %s: calculation did not reach normal NWChem completion\n' "${label}" >&2
        tail -40 "${out}" >&2
        return 1
    fi

    return 0
}

test_serial_scf_gradient() {
    local rundir="${WORK_DIR}/serial"
    local out="${rundir}/serial.out"
    local err="${rundir}/serial.err"
    local rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    mkdir -p "${rundir}"
    write_h2o_input "${rundir}/h2o.nw"

    if ( cd "${rundir}" && "${BINARY}" h2o.nw >"${out}" 2>"${err}" ); then
        :
    else
        rc=$?
        printf 'FAIL: nwchem h2o.nw exited with status %s\n' "${rc}" >&2
        cat "${err}" >&2
        tail -40 "${out}" >&2
        return 1
    fi

    if ! check_scf_output "serial" "${out}"; then
        return 1
    fi

    printf 'PASS: NWChem serial H2O ROHF/6-31G* SCF gradient produced converged energy\n'
    return 0
}

test_mpi_scf_gradient() {
    local rundir="${WORK_DIR}/mpi"
    local out="${rundir}/mpi.out"
    local err="${rundir}/mpi.err"
    local rc

    if ! command -v mpirun >/dev/null 2>&1; then
        printf 'FAIL: mpirun not found in PATH\n' >&2
        return 1
    fi

    mkdir -p "${rundir}"
    write_h2o_input "${rundir}/h2o.nw"

    if ( cd "${rundir}" && mpirun --oversubscribe -np 2 "${BINARY}" h2o.nw >"${out}" 2>"${err}" ); then
        :
    else
        rc=$?
        printf 'FAIL: mpirun -np 2 nwchem h2o.nw exited with status %s\n' "${rc}" >&2
        cat "${err}" >&2
        tail -40 "${out}" >&2
        return 1
    fi

    if ! check_scf_output "mpi" "${out}"; then
        return 1
    fi

    if ! grep -Eq 'nproc[[:space:]]*=[[:space:]]*2[[:space:]]*$' "${out}"; then
        printf 'FAIL: MPI run did not report nproc = 2\n' >&2
        grep -n "nproc" "${out}" >&2
        tail -40 "${out}" >&2
        return 1
    fi

    printf 'PASS: NWChem 2-rank MPI H2O ROHF/6-31G* SCF gradient produced converged energy\n'
    return 0
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/nwchem-test.XXXXXX")" || {
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    }

    test_serial_scf_gradient || failures=$((failures + 1))
    test_mpi_scf_gradient || failures=$((failures + 1))

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s) (expected release %s)\n' \
            "${failures}" "${EXPECTED_VERSION}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
