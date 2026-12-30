#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="gmx"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc version_line actual

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: gmx --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    version_line="$(printf '%s\n' "${output}" | grep -m1 '^GROMACS version:')"
    if [[ -z "${version_line}" ]]; then
        printf 'FAIL: GROMACS version line missing from gmx --version output\n%s\n' \
            "${output}" >&2
        return 1
    fi

    actual="${version_line#GROMACS version:}"
    actual="${actual//[[:space:]]/}"

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact GROMACS version: %s\n' "${actual}"
}

test_energy_minimization() {
    local rc

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/gromacs-test.XXXXXX")"

    cat > "${WORK_DIR}/ala.pdb" <<'PDB'
ATOM      1  N   ALA A   1       0.000   0.000   0.000  1.00  0.00           N
ATOM      2  CA  ALA A   1       1.458   0.000   0.000  1.00  0.00           C
ATOM      3  C   ALA A   1       2.009   1.420   0.000  1.00  0.00           C
ATOM      4  O   ALA A   1       1.251   2.390   0.000  1.00  0.00           O
ATOM      5  CB  ALA A   1       1.986  -0.760  -1.217  1.00  0.00           C
ATOM      6  N   ALA A   2       3.330   1.540   0.000  1.00  0.00           N
ATOM      7  CA  ALA A   2       3.845   2.840   0.000  1.00  0.00           C
ATOM      8  C   ALA A   2       5.360   2.900   0.000  1.00  0.00           C
ATOM      9  O   ALA A   2       6.000   1.900   0.000  1.00  0.00           O
ATOM     10  CB  ALA A   2       3.300   4.000  -0.800  1.00  0.00           C
ATOM     11  OXT ALA A   2       5.930   4.020   0.000  1.00  0.00           O
END
PDB

    if ( cd "${WORK_DIR}" && \
         gmx pdb2gmx -f ala.pdb -o conf.gro -p topol.top \
             -ff amber99sb-ildn -water tip3p -ignh </dev/null ) \
             >"${WORK_DIR}/pdb2gmx.out" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: gmx pdb2gmx exited %s\n' "${rc}" >&2
        tail -n 40 "${WORK_DIR}/pdb2gmx.out" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/conf.gro" || ! -s "${WORK_DIR}/topol.top" ]]; then
        printf 'FAIL: gmx pdb2gmx did not produce conf.gro and topol.top\n' >&2
        tail -n 40 "${WORK_DIR}/pdb2gmx.out" >&2
        return 1
    fi

    if ( cd "${WORK_DIR}" && \
         gmx editconf -f conf.gro -o boxed.gro -c -d 1.0 -bt cubic ) \
             >"${WORK_DIR}/editconf.out" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: gmx editconf exited %s\n' "${rc}" >&2
        tail -n 40 "${WORK_DIR}/editconf.out" >&2
        return 1
    fi

    if ( cd "${WORK_DIR}" && \
         gmx solvate -cp boxed.gro -cs spc216.gro -o solv.gro -p topol.top ) \
             >"${WORK_DIR}/solvate.out" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: gmx solvate exited %s\n' "${rc}" >&2
        tail -n 40 "${WORK_DIR}/solvate.out" >&2
        return 1
    fi

    cat > "${WORK_DIR}/em.mdp" <<'MDP'
integrator   = steep
nsteps       = 20
emtol        = 1000.0
emstep       = 0.01
cutoff-scheme = Verlet
rlist        = 0.8
coulombtype  = Cut-off
rcoulomb     = 0.8
vdwtype      = Cut-off
rvdw         = 0.8
pbc          = xyz
MDP

    if ( cd "${WORK_DIR}" && \
         gmx grompp -f em.mdp -c solv.gro -p topol.top -o em.tpr ) \
             >"${WORK_DIR}/grompp.out" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: gmx grompp exited %s\n' "${rc}" >&2
        tail -n 60 "${WORK_DIR}/grompp.out" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/em.tpr" ]]; then
        printf 'FAIL: gmx grompp did not produce em.tpr\n' >&2
        return 1
    fi

    if ( cd "${WORK_DIR}" && gmx mdrun -deffnm em ) \
             >"${WORK_DIR}/mdrun.out" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: gmx mdrun exited %s\n' "${rc}" >&2
        tail -n 60 "${WORK_DIR}/mdrun.out" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/em.gro" || ! -s "${WORK_DIR}/em.log" ]]; then
        printf 'FAIL: gmx mdrun did not produce em.gro and em.log\n' >&2
        return 1
    fi

    if ! grep -q 'Steepest Descents' "${WORK_DIR}/em.log"; then
        printf 'FAIL: em.log lacks Steepest Descents minimizer output\n' >&2
        tail -n 40 "${WORK_DIR}/em.log" >&2
        return 1
    fi

    if ! grep -q 'Potential Energy' "${WORK_DIR}/em.log"; then
        printf 'FAIL: em.log lacks Potential Energy result\n' >&2
        tail -n 40 "${WORK_DIR}/em.log" >&2
        return 1
    fi

    if ! grep -q 'Finished mdrun' "${WORK_DIR}/em.log"; then
        printf 'FAIL: em.log lacks Finished mdrun completion marker\n' >&2
        tail -n 40 "${WORK_DIR}/em.log" >&2
        return 1
    fi

    printf 'PASS: pdb2gmx/editconf/solvate/grompp/mdrun energy minimization completed\n'
    return 0
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_energy_minimization; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
