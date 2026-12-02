#!/bin/bash
# KunpengTest: version-evidence=upstream

# WannierTools does not ship a semantic-version output (no --version flag; the
# Fortran banner prints a hardcoded string that is not the image tag). Version
# correctness is verified by the pipeline against the upstream tag/commit
# (quanshengwu/wannier_tools, tag v<EXPECTED_VERSION>).
: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WT_BIN="wt.x"
WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

write_hr() {
    # Haldane model tight-binding Hamiltonian in Wannier90 _hr.dat format,
    # generated from examples/Haldane_model/haldane_hr_gen-trivial-insulator.py
    # (m=0.2, phi=pi/2, t1=1.0, t2=0.0 -> trivial insulator phase).
    cat > "$1" <<'HR_EOF'
Haldane model trivial insulator (m=0.2, phi=pi/2, t1=1.0, t2=0.0)
2
7
1 1 1 1 1 1 1
0 0 0 1 1 0.2 0.0
0 0 0 1 2 1.0 0.0
0 0 0 2 1 1.0 0.0
0 0 0 2 2 -0.2 0.0
1 0 0 1 1 0.0 0.0
1 0 0 1 2 0.0 0.0
1 0 0 2 1 1.0 0.0
1 0 0 2 2 0.0 0.0
0 1 0 1 1 0.0 0.0
0 1 0 1 2 1.0 0.0
0 1 0 2 1 0.0 0.0
0 1 0 2 2 0.0 0.0
1 1 0 1 1 0.0 0.0
1 1 0 1 2 0.0 0.0
1 1 0 2 1 0.0 0.0
1 1 0 2 2 0.0 0.0
-1 0 0 1 1 0.0 0.0
-1 0 0 1 2 1.0 0.0
-1 0 0 2 1 0.0 0.0
-1 0 0 2 2 0.0 0.0
0 -1 0 1 1 0.0 0.0
0 -1 0 1 2 0.0 0.0
0 -1 0 2 1 1.0 0.0
0 -1 0 2 2 0.0 0.0
-1 -1 0 1 1 0.0 0.0
-1 -1 0 1 2 0.0 0.0
-1 -1 0 2 1 0.0 0.0
-1 -1 0 2 2 0.0 0.0
HR_EOF
}

write_wtin() {
    # Control input for a minimal bulk-band (kpath) run, taken from
    # examples/Haldane_model/wt.in-trivial-insulator with only BulkBand_calc
    # enabled; all structure cards kept for the reader.
    cat > "$1" <<'WT_EOF'
&TB_FILE
Hrfile = "Haldane_hr.dat"
/

&CONTROL
BulkBand_calc         = T
BulkBand_plane_calc   = F
SlabBand_calc         = F
SlabSS_calc           = F
Wanniercenter_calc    = F
BerryCurvature_calc   = F
/

&SYSTEM
NSLAB = 10
NumOccupied = 1
SOC = 0
E_FERMI = 0
/

&PARAMETERS
OmegaNum = 100
OmegaMin = -5.0
OmegaMax =  5.0
Nk1 = 60
Nk2 = 60
NP = 1
/

LATTICE
Angstrom
2.1377110  -1.2342080   0.0000000
0.0000000   2.4684160   0.0000000
0.0000000   0.0000000   10.000000

ATOM_POSITIONS
2
Direct
C 0.333333 0.666667 0.500000
C 0.666667 0.333333 0.500000

PROJECTORS
1 1
C pz
C pz

SURFACE
 0  0  1
 1  0  0
 0  1  0

KPATH_BULK
3
  M   0.50000  0.00000  0.00000   K' -.33333   -.33333  0.00000
  K'  -.33333  -.33333  0.00000   G  0.00000   0.00000  0.00000
  G   0.00000  0.00000  0.00000   K  0.33333   0.33333  0.00000

KPATH_SLAB
1
0 0.0 0.0 1 0. 1.0

KPLANE_SLAB
-0.5 -0.5
 1.0  0.0
 0.0  1.0

KPLANE_BULK
 0.00  0.00  0.00
 1.00  0.00  0.00
 0.00  1.00  0.00
WT_EOF
}

test_binary() {
    if command -v "${WT_BIN}" >/dev/null 2>&1; then
        printf 'PASS: %s binary available on PATH\n' "${WT_BIN}"
        return 0
    fi
    printf 'FAIL: %s binary not found on PATH\n' "${WT_BIN}"
    return 1
}

test_core_calculation() {
    local rc count pid

    if ! command -v "${WT_BIN}" >/dev/null 2>&1; then
        printf 'FATAL: %s not found, cannot run calculation\n' "${WT_BIN}"
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/wt-test.XXXXXX")"
    write_hr "${WORKDIR}/Haldane_hr.dat"
    write_wtin "${WORKDIR}/wt.in"

    ( cd "${WORKDIR}" && "${WT_BIN}" >stdout.log 2>stderr.log ) &
    pid=$!

    count=0
    while kill -0 "${pid}" 2>/dev/null; do
        count=$((count + 1))
        if [ "${count}" -gt 120 ]; then
            kill "${pid}" 2>/dev/null
            printf 'FAIL: %s did not finish within 120s\n' "${WT_BIN}"
            return 1
        fi
        sleep 1
    done
    wait "${pid}"
    rc=$?

    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: %s exited with code %s\n' "${WT_BIN}" "${rc}"
        return 1
    fi

    if [ ! -s "${WORKDIR}/WT.out" ]; then
        printf 'FAIL: WT.out was not produced by %s\n' "${WT_BIN}"
        return 1
    fi

    if ! grep -q "Welcome to WannierTools." "${WORKDIR}/WT.out"; then
        printf 'FAIL: WT.out missing startup banner\n'
        return 1
    fi

    if ! grep -q "Congratulations! you finished the calculation." "${WORKDIR}/WT.out"; then
        printf 'FAIL: WT.out missing completion footer\n'
        return 1
    fi

    if [ ! -s "${WORKDIR}/bulkek.dat" ]; then
        printf 'FAIL: bulk band output bulkek.dat missing or empty\n'
        return 1
    fi

    printf 'PASS: Haldane model bulk band calculation completed (WT.out + bulkek.dat)\n'
    return 0
}

main() {
    local failures=0

    test_binary || failures=$((failures + 1))
    test_core_calculation || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi

    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
