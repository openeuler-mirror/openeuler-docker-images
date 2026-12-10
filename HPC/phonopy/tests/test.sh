#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v phonopy >/dev/null 2>&1; then
        printf 'FAIL: phonopy binary not found in PATH\n' >&2
        return 1
    fi

    if output="$(python3 -c 'import phonopy; print(phonopy.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: phonopy version query exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_displacement_generation() {
    local output rc n_disps f

    if ! command -v phonopy-init >/dev/null 2>&1; then
        printf 'FAIL: phonopy-init binary not found in PATH\n' >&2
        return 1
    fi

    WORKDIR="$(mktemp -d)"

    cat > "${WORKDIR}/POSCAR-unitcell" <<'POSCAR'
Na Cl
   1.00000000000000
     5.6903014761756712    0.0000000000000000    0.0000000000000000
     0.0000000000000000    5.6903014761756712    0.0000000000000000
     0.0000000000000000    0.0000000000000000    5.6903014761756712
   4   4
Direct
  0.0000000000000000  0.0000000000000000  0.0000000000000000
  0.0000000000000000  0.5000000000000000  0.5000000000000000
  0.5000000000000000  0.0000000000000000  0.5000000000000000
  0.5000000000000000  0.5000000000000000  0.0000000000000000
  0.5000000000000000  0.5000000000000000  0.5000000000000000
  0.5000000000000000  0.0000000000000000  0.0000000000000000
  0.0000000000000000  0.5000000000000000  0.0000000000000000
  0.0000000000000000  0.0000000000000000  0.5000000000000000
POSCAR

    if output="$(cd "${WORKDIR}" && phonopy-init -d --dim 2 2 2 --pa auto -c POSCAR-unitcell 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: phonopy-init exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    for f in SPOSCAR phonopy_disp.yaml; do
        if [[ ! -s "${WORKDIR}/${f}" ]]; then
            printf 'FAIL: phonopy-init did not create non-empty %s\n' \
                "${f}" >&2
            return 1
        fi
    done

    if ! python3 - "${WORKDIR}/phonopy_disp.yaml" <<'PY'
import math
import sys

import yaml

with open(sys.argv[1], encoding="utf-8") as handle:
    data = yaml.safe_load(handle)

expected_matrix = [[2, 0, 0], [0, 2, 0], [0, 0, 2]]
matrix = data.get("supercell_matrix")
if matrix != expected_matrix:
    raise SystemExit(f"supercell_matrix mismatch: {matrix!r}")

supercell = data.get("supercell") or {}
points = supercell.get("points") or []
if len(points) != 64:
    raise SystemExit(f"supercell atom count mismatch: {len(points)}")

displacements = data.get("displacements") or []
if not displacements:
    raise SystemExit("phonopy_disp.yaml contains no displacements")
for entry in displacements:
    vector = entry.get("displacement") or []
    if len(vector) != 3:
        raise SystemExit(f"bad displacement vector: {vector!r}")
    norm = math.sqrt(sum(float(component) ** 2 for component in vector))
    if abs(norm - 0.01) > 1e-6:
        raise SystemExit(f"displacement magnitude mismatch: {norm}")

print(
    f"verified matrix={matrix} atoms={len(points)} "
    f"displacements={len(displacements)}"
)
PY
    then
        printf 'FAIL: generated phonopy_disp.yaml failed structural verification\n' >&2
        return 1
    fi

    n_disps=0
    for f in "${WORKDIR}"/POSCAR-[0-9][0-9][0-9]; do
        if [[ -f "${f}" ]]; then
            n_disps=$((n_disps + 1))
        fi
    done
    if (( n_disps < 1 )); then
        printf 'FAIL: no POSCAR-<number> displacement files were generated\n' >&2
        return 1
    fi

    printf 'PASS: generated %s displaced supercell file(s) in a 2x2x2 supercell\n' \
        "${n_disps}"
}

main() {
    local failures=0

    test_version || failures=$((failures + 1))
    test_displacement_generation || failures=$((failures + 1))

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
