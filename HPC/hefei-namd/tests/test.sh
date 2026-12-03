#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Hefei-NAMD is compiled from an upstream git clone that the Dockerfile does not
# pin, and none of the shipped programs (namd, namdk, dish, vaspwfc,
# vaspwfc_gam) print a semantic version. The image therefore has no independent
# version output; the pipeline validates the upstream tag/commit, and this
# script only exercises real functionality.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Run a command inside a directory with a bounded wall-clock wait, without
# depending on the external `timeout` utility being installed in the image.
# Usage: run_bounded <seconds> <stdout_file> <stderr_file> <dir> <command...>
run_bounded() {
    local limit="$1"
    local out="$2"
    local err="$3"
    local dir="$4"
    shift 4

    ( cd "${dir}" && exec "$@" ) >"${out}" 2>"${err}" &
    local pid=$!
    local waited=0

    while kill -0 "${pid}" 2>/dev/null; do
        if [ "${waited}" -ge "${limit}" ]; then
            kill "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null
            return 124
        fi
        sleep 1
        waited=$((waited + 1))
    done

    wait "${pid}"
}

# Plain-text couplings and eigenvalues as consumed by Hefei-NAMD when
# LCPTXT=.true. and a COUPCAR file exists (src/namd/couplings.f90 TDCoupIJ ->
# readNaEig, and src/namdK/couplings.f90 readNaEig). NSW=6 steps, NBASIS=2.
# The Gamma version reads NSW-1=5 rows, the k-point version reads NSW=6 rows,
# so six rows serve both.
write_eig_nat_tables() {
    local dir="$1"

    cat > "${dir}/EIGTXT" <<'EOF'
-1.000000 1.000000
-0.990000 1.010000
-0.980000 1.020000
-0.970000 1.030000
-0.960000 1.040000
-0.950000 1.050000
EOF

    cat > "${dir}/NATXT" <<'EOF'
0.000000 0.050000 -0.050000 0.000000
0.000000 0.050000 -0.050000 0.000000
0.000000 0.050000 -0.050000 0.000000
0.000000 0.050000 -0.050000 0.000000
0.000000 0.050000 -0.050000 0.000000
0.000000 0.050000 -0.050000 0.000000
EOF

    # TDCoupIJ only checks that COUPCAR exists before switching to the plain
    # text EIGTXT/NATXT path, so an empty placeholder is sufficient.
    : > "${dir}/COUPCAR"

    # NSAMPLE=1: NAMDTINI=1, INIBAND=2.
    printf '1 2\n' > "${dir}/INICON"
}

# The DISH executable stores the coupling matrix as COMPLEX in
# src/dish/couplings.f90, so list-directed input requires one parenthesised
# (re,im) pair per matrix element. It also needs the pure-dephasing-time matrix
# DEPHTIME (diinit) read by src/dish/fileio.f90.
write_dish_tables() {
    local dir="$1"

    cat > "${dir}/EIGTXT" <<'EOF'
-1.000000 1.000000
-0.990000 1.010000
-0.980000 1.020000
-0.970000 1.030000
-0.960000 1.040000
-0.950000 1.050000
EOF

    cat > "${dir}/NATXT" <<'EOF'
(0.0,0.0) (0.05,0.0) (-0.05,0.0) (0.0,0.0)
(0.0,0.0) (0.05,0.0) (-0.05,0.0) (0.0,0.0)
(0.0,0.0) (0.05,0.0) (-0.05,0.0) (0.0,0.0)
(0.0,0.0) (0.05,0.0) (-0.05,0.0) (0.0,0.0)
(0.0,0.0) (0.05,0.0) (-0.05,0.0) (0.0,0.0)
(0.0,0.0) (0.05,0.0) (-0.05,0.0) (0.0,0.0)
EOF

    cat > "${dir}/DEPHTIME" <<'EOF'
0.0 10.0
10.0 0.0
EOF

    : > "${dir}/COUPCAR"
    printf '1 2\n' > "${dir}/INICON"
}

# Validate a Hefei-NAMD SHPROP file: one header block beginning with '#',
# exactly <rows> data rows of "<time> <energy> <pop_1> ... <pop_nbasis>",
# strictly increasing time, non-negative populations summing to 1, and the
# first time equal to <t0>.
validate_shprop() {
    local file="$1"
    local rows="$2"
    local nbasis="$3"
    local t0="$4"

    python3 - "${file}" "${rows}" "${nbasis}" "${t0}" <<'PY'
import math
import sys

path = sys.argv[1]
expected_rows = int(sys.argv[2])
nbasis = int(sys.argv[3])
first_time = float(sys.argv[4])

try:
    handle = open(path, "r")
except OSError as exc:
    sys.stderr.write("cannot open %s: %s\n" % (path, exc))
    sys.exit(1)

data = []
with handle:
    for line in handle:
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        data.append(stripped.split())

if len(data) != expected_rows:
    sys.stderr.write(
        "expected %d data rows, found %d\n" % (expected_rows, len(data))
    )
    sys.exit(1)

previous = -1.0e308
for index, fields in enumerate(data):
    if len(fields) != 2 + nbasis:
        sys.stderr.write(
            "row %d has %d fields, expected %d\n"
            % (index + 1, len(fields), 2 + nbasis)
        )
        sys.exit(1)

    try:
        values = [float(value) for value in fields]
    except ValueError:
        sys.stderr.write("row %d is not numeric\n" % (index + 1))
        sys.exit(1)

    if not all(math.isfinite(value) for value in values):
        sys.stderr.write("row %d contains non-finite values\n" % (index + 1))
        sys.exit(1)

    time_value = values[0]
    populations = values[2:]

    if time_value <= previous:
        sys.stderr.write("time column is not increasing at row %d\n" % (index + 1))
        sys.exit(1)
    previous = time_value

    if abs(sum(populations) - 1.0) > 1.0e-6:
        sys.stderr.write(
            "populations at row %d sum to %.9f instead of 1\n"
            % (index + 1, sum(populations))
        )
        sys.exit(1)

    if any(population < -1.0e-9 for population in populations):
        sys.stderr.write("negative population at row %d\n" % (index + 1))
        sys.exit(1)

if abs(float(data[0][0]) - first_time) > 1.0e-6:
    sys.stderr.write(
        "first row time %.6f does not match expected %.6f\n"
        % (float(data[0][0]), first_time)
    )
    sys.exit(1)
PY
}

test_namd_fssh() {
    local dir out err rc

    if ! command -v namd >/dev/null 2>&1; then
        echo "FAIL: namd executable not found on PATH"
        return 1
    fi

    dir="${WORKDIR}/namd-gamma"
    mkdir -p "${dir}"
    write_eig_nat_tables "${dir}"

    # src/namd/fileio.f90 namelist NAMDPARA. lcpext=.true. selects the plain
    # text EIGTXT/NATXT couplings path instead of reading WAVECAR files.
    cat > "${dir}/inp" <<'EOF'
&NAMDPARA
 bmin = 1, bmax = 2, nsw = 6, nbands = 2,
 potim = 1.0, ntraj = 20, nelm = 10, temp = 300.0,
 rundir = 'run',
 lhole = .false., lshp = .true., lcpext = .true.,
 namdtime = 5, nsample = 1,
 tbinit = 'INICON'
/
EOF

    out="${dir}/namd.stdout"
    err="${dir}/namd.stderr"
    run_bounded 60 "${out}" "${err}" "${dir}" namd
    rc=$?

    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: namd exited with status ${rc}"
        [ -s "${err}" ] && tail -n 10 "${err}" >&2
        return 1
    fi

    if ! grep -qF 'CPU Time [s]:' "${out}"; then
        echo "FAIL: namd did not report its completion timing line"
        return 1
    fi

    if [ ! -s "${dir}/SHPROP.1" ]; then
        echo "FAIL: namd did not write SHPROP.1"
        return 1
    fi

    if ! validate_shprop "${dir}/SHPROP.1" 5 2 1.0; then
        echo "FAIL: namd SHPROP.1 is not a valid surface-hopping population trajectory"
        return 1
    fi

    echo "PASS: namd Gamma-point FSSH produced normalized populations from EIGTXT/NATXT"
    return 0
}

test_namdk_fssh() {
    local dir out err rc

    if ! command -v namdk >/dev/null 2>&1; then
        echo "FAIL: namdk executable not found on PATH"
        return 1
    fi

    dir="${WORKDIR}/namd-kpoint"
    mkdir -p "${dir}"
    write_eig_nat_tables "${dir}"

    # src/namdK/fileio.f90 namelist NAMDPARA; NELM must be even. The k-point
    # code reads NSW rows of EIGTXT/NATXT before running Trotter propagation
    # and surface hopping.
    cat > "${dir}/inp" <<'EOF'
&NAMDPARA
 bmin = 1, bmax = 2, nsw = 6, nbands = 2,
 potim = 1.0, ntraj = 20, nelm = 10, temp = 300.0,
 rundir = 'run',
 lhole = .false., lshp = .true., lcpext = .true.,
 namdtime = 5, realtime = 5, nsample = 1,
 tbinit = 'INICON'
/
EOF

    out="${dir}/namdk.stdout"
    err="${dir}/namdk.stderr"
    run_bounded 60 "${out}" "${err}" "${dir}" namdk
    rc=$?

    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: namdk exited with status ${rc}"
        [ -s "${err}" ] && tail -n 10 "${err}" >&2
        return 1
    fi

    if ! grep -qF 'CPU Time in runSH [s]:' "${out}"; then
        echo "FAIL: namdk did not report its surface-hopping completion line"
        return 1
    fi

    if [ ! -s "${dir}/SHPROP.1" ]; then
        echo "FAIL: namdk did not write SHPROP.1"
        return 1
    fi

    if ! validate_shprop "${dir}/SHPROP.1" 5 2 0.0; then
        echo "FAIL: namdk SHPROP.1 is not a valid surface-hopping population trajectory"
        return 1
    fi

    echo "PASS: namdk k-point FSSH produced normalized populations from EIGTXT/NATXT"
    return 0
}

test_dish() {
    local dir out err rc

    if ! command -v dish >/dev/null 2>&1; then
        echo "FAIL: dish executable not found on PATH"
        return 1
    fi

    dir="${WORKDIR}/dish"
    mkdir -p "${dir}"
    write_dish_tables "${dir}"

    # src/dish/fileio.f90 namelist NAMDPARA: ldish=.true. requires the
    # DEPHTIME pure-dephasing-time matrix in addition to EIGTXT/NATXT.
    cat > "${dir}/inp" <<'EOF'
&NAMDPARA
 bmin = 1, bmax = 2, nsw = 6, nbands = 2,
 potim = 1.0, ntraj = 20, nelm = 10, temp = 300.0,
 rundir = 'run',
 lhole = .false., ldish = .true., lcpext = .true.,
 namdtime = 5, realtime = 5, nsample = 1,
 tbinit = 'INICON', diinit = 'DEPHTIME'
/
EOF

    out="${dir}/dish.stdout"
    err="${dir}/dish.stderr"
    run_bounded 60 "${out}" "${err}" "${dir}" dish
    rc=$?

    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: dish exited with status ${rc}"
        [ -s "${err}" ] && tail -n 10 "${err}" >&2
        return 1
    fi

    if ! grep -qF 'CPU Time in runDISH [s]:' "${out}"; then
        echo "FAIL: dish did not report its decoherence-run completion line"
        return 1
    fi

    if [ ! -s "${dir}/SHPROP.1" ] || [ ! -s "${dir}/RECOMB.1" ]; then
        echo "FAIL: dish did not write both SHPROP.1 and RECOMB.1"
        return 1
    fi

    if ! validate_shprop "${dir}/SHPROP.1" 5 2 1.0; then
        echo "FAIL: dish SHPROP.1 is not a valid DISH population trajectory"
        return 1
    fi

    echo "PASS: dish DISH run produced normalized populations and recombination output"
    return 0
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/hefei-namd-test.XXXXXX")" || {
        echo "FATAL: cannot create temporary work directory" >&2
        return 1
    }

    if ! test_namd_fssh; then
        failures=$((failures + 1))
    fi
    if ! test_namdk_fssh; then
        failures=$((failures + 1))
    fi
    if ! test_dish; then
        failures=$((failures + 1))
    fi

    if [ "${failures}" -ne 0 ]; then
        echo "TESTS_FAILED: ${failures} failure(s)" >&2
        return 1
    fi

    echo "ALL_TESTS_PASSED"
    return 0
}

main "$@"
