#!/bin/bash
# KunpengTest: version-evidence=upstream

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# Version evidence note (Tier 3):
# ParaFEM builds to bare Fortran/MPI binaries that expose no --version output,
# and the image installs only bin/, include/ and lib/ (no rpm/dpkg metadata, no
# VERSION file). The upstream build pins the sources with
# `git clone --branch 5.0.3` (parafem/build/mk_defs.inc sets VERSION=5.0.3 but
# that file is not copied into the image). The image is therefore exercised with
# a real finite-element solve below, and the version is reconciled by the
# pipeline against the upstream `5.0.3` tag.

export PATH="/usr/local/parafem/bin:/usr/lib64/openmpi/bin:${PATH}"
export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Write a minimal but complete p121 input deck: a single 20-node hexahedron
# (Smith & Griffiths node ordering used by the 5th-edition shape functions),
# fully clamped on its z=-1 face, with one point load on a free node.
write_p121_inputs() {
    local d="$1"
    local job="p121_test"

    cat > "${d}/${job}.dat" <<'DAT_EOF'
'hexahedron'
1
1
1 20 8 8 20 1
0.1000E+03  0.3000E+00  0.1000E-04  2000
DAT_EOF

    cat > "${d}/${job}.d" <<'D_EOF'
*THREE_DIMENSIONAL
*NODES
1 -1.0 -1.0 -1.0
2 -1.0 -1.0  0.0
3 -1.0 -1.0  1.0
4  0.0 -1.0  1.0
5  1.0 -1.0  1.0
6  1.0 -1.0  0.0
7  1.0 -1.0 -1.0
8  0.0 -1.0 -1.0
9 -1.0  0.0 -1.0
10 -1.0  0.0  1.0
11  1.0  0.0  1.0
12  1.0  0.0 -1.0
13 -1.0  1.0 -1.0
14 -1.0  1.0  0.0
15 -1.0  1.0  1.0
16  0.0  1.0  1.0
17  1.0  1.0  1.0
18  1.0  1.0  0.0
19  1.0  1.0 -1.0
20  0.0  1.0 -1.0
*ELEMENTS
1 3 20 1 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 1
D_EOF

    cat > "${d}/${job}.bnd" <<'BND_EOF'
1 0 0 0
7 0 0 0
8 0 0 0
9 0 0 0
12 0 0 0
13 0 0 0
19 0 0 0
20 0 0 0
BND_EOF

    cat > "${d}/${job}.lds" <<'LDS_EOF'
3 0.0 0.0 -1.0
LDS_EOF
}

test_p121_solve() {
    local job="p121_test"
    local stdout_file stderr_file res_file rc marker

    if ! command -v p121 >/dev/null 2>&1; then
        printf 'FATAL: p121 not found in PATH\n' >&2
        return 1
    fi
    if ! command -v mpirun >/dev/null 2>&1; then
        printf 'FATAL: mpirun not found in PATH\n' >&2
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/parafem-test.XXXXXX")"
    write_p121_inputs "${WORKDIR}"

    stdout_file="${WORKDIR}/solve.stdout"
    stderr_file="${WORKDIR}/solve.stderr"
    res_file="${WORKDIR}/${job}.res"

    if ( cd "${WORKDIR}" && mpirun --allow-run-as-root -np 1 p121 "${job}" \
            >"${stdout_file}" 2>"${stderr_file}" ); then
        :
    else
        rc=$?
        printf 'FAIL: p121 solve exited %s\n' "${rc}"
        tail -n 20 "${stderr_file}" >&2 || true
        return 1
    fi

    if [ ! -s "${res_file}" ]; then
        printf 'FAIL: p121 did not produce %s.res\n' "${job}"
        return 1
    fi

    for marker in \
        "This job ran on" \
        "The total load is:" \
        "The number of iterations to convergence was" \
        "The central nodal displacement is :" \
        "This analysis took"; do
        if ! grep -q "${marker}" "${res_file}"; then
            printf 'FAIL: p121 .res missing marker: %s\n' "${marker}"
            return 1
        fi
    done

    if [ ! -s "${WORKDIR}/${job}.ensi.DISPL-000001" ]; then
        printf 'FAIL: p121 did not produce the displacement output file\n'
        return 1
    fi

    printf 'PASS: p121 3D elastic solve completed (read mesh, assemble, PCG solve, write results)\n'
    return 0
}

main() {
    local failures=0

    test_p121_solve || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi

    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
