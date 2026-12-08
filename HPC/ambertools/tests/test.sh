#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# AmberTools does not install a suite-wide CLI that prints the AmberTools
# release version: the only installed version metadata is per-component
# Python package metadata (e.g. pdb4amber==22.0, ParmEd==0+unknown), which is
# not the AmberTools release identified by the image directory/tag.  The
# release is therefore cross-checked upstream by the pipeline from the
# AmberTools artifact/Dockerfile, and this script verifies the installed
# suite's real functionality inside the running container instead.
: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# The image's default CMD is `tleap`; it is a statically linked executable
# that loads the installed force-field/parameter files from $AMBERHOME/dat.
TLEAP_BIN="tleap"
AMBERHOME="${AMBERHOME:-/opt/amber24}"

# Bound each tleap invocation without depending on the external `timeout`
# tool (not guaranteed to be present in the openEuler base image).
TLEAP_LIMIT_SECONDS=180

WORKDIR=""
RUN_PID=""

cleanup() {
    if [ -n "${RUN_PID}" ] && kill -0 "${RUN_PID}" 2>/dev/null; then
        kill "${RUN_PID}" 2>/dev/null
        wait "${RUN_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Run tleap from a writable working directory (it writes ./leap.log), bounding
# the wall-clock time by polling the child process.
run_tleap() {
    local dir="$1" script="$2" log="$3" count=0

    ( cd "${dir}" && exec "${TLEAP_BIN}" -f "${script}" >"${log}" 2>&1 ) &
    RUN_PID=$!

    while kill -0 "${RUN_PID}" 2>/dev/null; do
        if [ "${count}" -ge "${TLEAP_LIMIT_SECONDS}" ]; then
            kill "${RUN_PID}" 2>/dev/null
            wait "${RUN_PID}" 2>/dev/null
            RUN_PID=""
            return 124
        fi
        sleep 1
        count=$((count + 1))
    done

    wait "${RUN_PID}"
    local rc=$?
    RUN_PID=""
    return "${rc}"
}

# First integer of the %FLAG POINTERS block is NATOM in an Amber prmtop.
prmtop_natom() {
    awk '/^%FLAG POINTERS/{getline; getline; print $1; exit}' "$1" 2>/dev/null
}

# Second line of an Amber inpcrd holds the atom count.
inpcrd_natom() {
    awk 'NR==2{print $1; exit}' "$1" 2>/dev/null
}

test_tleap_build() {
    local dir="${WORKDIR}/build"
    local script="${dir}/build.leap"
    local log="${dir}/build.log"
    local prmtop="${dir}/pep.prmtop"
    local inpcrd="${dir}/pep.inpcrd"
    local pdb="${dir}/pep.pdb"
    local rc natom_p natom_i natom_pdb

    if ! mkdir -p "${dir}"; then
        printf 'FAIL: could not create build work directory\n'
        return 1
    fi

    cat > "${script}" <<'LEAP_EOF'
source leaprc.protein.ff14SB
peptide = sequence { ALA GLY SER }
saveamberparm peptide pep.prmtop pep.inpcrd
savepdb peptide pep.pdb
quit
LEAP_EOF

    run_tleap "${dir}" "build.leap" "${log}"
    rc=$?
    if [ "${rc}" -eq 124 ]; then
        printf 'FAIL: tleap force-field build exceeded %s seconds\n' "${TLEAP_LIMIT_SECONDS}"
        return 1
    fi
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: tleap force-field build exited %s\n' "${rc}" >&2
        tail -n 20 "${log}" >&2
        return 1
    fi
    if ! grep -q 'Exiting LEaP: Errors = 0;' "${log}"; then
        printf 'FAIL: tleap reported errors while building ALA-GLY-SER\n' >&2
        grep -E 'Fatal Error|Error from the parser|Exiting LEaP' "${log}" >&2
        return 1
    fi

    if [ ! -s "${prmtop}" ] || [ ! -s "${inpcrd}" ] || [ ! -s "${pdb}" ]; then
        printf 'FAIL: tleap did not write a complete prmtop/inpcrd/pdb set\n' >&2
        return 1
    fi
    if ! grep -q '^%VERSION' "${prmtop}" || ! grep -q '^%FLAG POINTERS' "${prmtop}"; then
        printf 'FAIL: generated prmtop lacks Amber topology header blocks\n' >&2
        return 1
    fi

    natom_p="$(prmtop_natom "${prmtop}")"
    natom_i="$(inpcrd_natom "${inpcrd}")"
    natom_pdb="$(grep -c '^ATOM' "${pdb}")"

    case "${natom_p}" in
        ''|*[!0-9]*)
            printf 'FAIL: could not parse NATOM from prmtop\n' >&2
            return 1
            ;;
    esac
    if [ "${natom_p}" -le 0 ]; then
        printf 'FAIL: prmtop reports non-positive NATOM (%s)\n' "${natom_p}" >&2
        return 1
    fi
    if [ "${natom_p}" != "${natom_i}" ] || [ "${natom_p}" != "${natom_pdb}" ]; then
        printf 'FAIL: atom counts disagree across formats: prmtop=%s inpcrd=%s pdb=%s\n' \
            "${natom_p}" "${natom_i}" "${natom_pdb}" >&2
        return 1
    fi

    printf 'PASS: tleap built ALA-GLY-SER with ff14SB; %s atoms consistent across prmtop/inpcrd/pdb\n' \
        "${natom_p}"
    return 0
}

test_tleap_solvate() {
    local dir="${WORKDIR}/solvate"
    local script="${dir}/solvate.leap"
    local log="${dir}/solvate.log"
    local prmtop="${dir}/solv.prmtop"
    local inpcrd="${dir}/solv.inpcrd"
    local rc natom_p natom_i added

    if ! mkdir -p "${dir}"; then
        printf 'FAIL: could not create solvate work directory\n'
        return 1
    fi

    cat > "${script}" <<'LEAP_EOF'
source leaprc.protein.ff14SB
source leaprc.water.tip3p
peptide = sequence { ALA GLY SER }
solvatebox peptide TIP3PBOX 8.0
saveamberparm peptide solv.prmtop solv.inpcrd
quit
LEAP_EOF

    run_tleap "${dir}" "solvate.leap" "${log}"
    rc=$?
    if [ "${rc}" -eq 124 ]; then
        printf 'FAIL: tleap solvation exceeded %s seconds\n' "${TLEAP_LIMIT_SECONDS}"
        return 1
    fi
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: tleap solvation exited %s\n' "${rc}" >&2
        tail -n 20 "${log}" >&2
        return 1
    fi
    if ! grep -q 'Exiting LEaP: Errors = 0;' "${log}"; then
        printf 'FAIL: tleap reported errors while solvating the peptide\n' >&2
        grep -E 'Fatal Error|Error from the parser|Exiting LEaP' "${log}" >&2
        return 1
    fi

    added="$(sed -n 's/.*Added \([0-9][0-9]*\) residues.*/\1/p' "${log}" | head -n 1)"
    case "${added}" in
        ''|*[!0-9]*)
            printf 'FAIL: tleap did not report how many solvent residues were added\n' >&2
            return 1
            ;;
    esac
    if [ "${added}" -le 0 ]; then
        printf 'FAIL: tleap added no solvent residues (%s)\n' "${added}" >&2
        return 1
    fi

    if [ ! -s "${prmtop}" ] || [ ! -s "${inpcrd}" ]; then
        printf 'FAIL: tleap did not write the solvated prmtop/inpcrd pair\n' >&2
        return 1
    fi
    if ! grep -q 'WAT' "${prmtop}"; then
        printf 'FAIL: solvated topology contains no TIP3P water residues\n' >&2
        return 1
    fi

    natom_p="$(prmtop_natom "${prmtop}")"
    natom_i="$(inpcrd_natom "${inpcrd}")"
    case "${natom_p}" in
        ''|*[!0-9]*)
            printf 'FAIL: could not parse NATOM from solvated prmtop\n' >&2
            return 1
            ;;
    esac
    if [ "${natom_p}" != "${natom_i}" ]; then
        printf 'FAIL: solvated atom counts disagree: prmtop=%s inpcrd=%s\n' \
            "${natom_p}" "${natom_i}" >&2
        return 1
    fi

    printf 'PASS: tleap solvated ALA-GLY-SER with %s TIP3P residues (%s atoms, prmtop/inpcrd agree)\n' \
        "${added}" "${natom_p}"
    return 0
}

main() {
    local failures=0

    if ! command -v "${TLEAP_BIN}" >/dev/null 2>&1; then
        printf 'FATAL: %s not found in PATH\n' "${TLEAP_BIN}"
        return 1
    fi
    if [ ! -d "${AMBERHOME}/dat/leap/cmd" ]; then
        printf 'FATAL: AmberTools LEaP data directory not found under %s\n' "${AMBERHOME}"
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/ambertools-test.XXXXXX")"
    if [ ! -d "${WORKDIR}" ]; then
        printf 'FATAL: could not create temporary work directory\n'
        return 1
    fi

    test_tleap_build || failures=$((failures + 1))
    test_tleap_solvate || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
