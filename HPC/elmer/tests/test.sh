#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Elmer's CMake build embeds only MAJOR.MINOR (26.2) into the binaries
# (ELMER_FEM_VERSION in CMakeLists.txt). The patch level (".1") exists only in
# the upstream release tag "release-26.2.1", so neither ElmerSolver nor
# ElmerGrid exposes an exact "26.2.1" semantic version inside the image.
# The image version is therefore checked by the pipeline against the upstream
# tag/commit/artifact evidence; this test performs real functional assertions
# only and never fabricates a version check.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# Elmer is built against OpenMPI. ElmerSolver is invoked directly (single
# process), but keep these set so an MPI-aware launch never trips over the
# "running as root" refusal in container environments.
export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/elmer-test.XXXXXX")"

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Minimal structured 2D grid description consumed by ElmerGrid (method 1).
# This is the canonical format shipped in elmergrid/tests/serial/rect.grd and
# yields a 10x10 quadrilateral mesh of the unit square.
write_grd() {
    local dir="$1"
    cat > "${dir}/square.grd" <<'GRD_EOF'
***** ElmerGrid input file for structured grid generation *****
Version = 210903
Coordinate System = Cartesian 2D
Subcell Divisions in 2D = 1 1
Subcell Limits 1 = 0 1
Subcell Limits 2 = 0 1
Material Structure in 2D
  1
End
Materials Interval = 1 1
Boundary Definitions
! type     out      int      double   of the boundaries
  1        0        1        1
End
Element Degree = 1
Surface Elements = 100
GRD_EOF
}

# Steady heat-conduction case: copper plate with a uniform internal heat
# source, all outer boundaries held at 293 K. "Equation = Heat Equation" maps
# to the built-in HeatSolve solver (legacy mapping in fem/src/MainUtils.F90),
# so no explicit Procedure keyword is required.
write_sif() {
    local dir="$1"
    cat > "${dir}/case.sif" <<'SIF_EOF'
Header
  CHECK KEYWORDS Warn
  Mesh DB "." "square"
  Include Path ""
  Results Directory ""
End

Simulation
  Max Output Level = 4
  Coordinate System = "Cartesian"
  Coordinate Mapping(3) = 1 2 3
  Simulation Type = Steady State
  Output Intervals = 1
  Steady State Max Iterations = 1
  Post File = "case.vtu"
End

Constants
  Gravity(4) = 0 -1 0 9.82
  Stefan Boltzmann = 5.67e-08
End

Body 1
  Name = "Plate"
  Equation = 1
  Material = 1
  Body Force = 1
End

Solver 1
  Exec Solver = "Always"
  Equation = "Heat Equation"
  Variable = "Temperature"
  Variable Dofs = 1
  Linear System Solver = "Iterative"
  Linear System Iterative Method = "BiCGStab"
  Linear System Max Iterations = 1000
  Linear System Convergence Tolerance = 1.0e-08
  Linear System Abort Not Converged = True
  Linear System Preconditioning = "ILU0"
  Linear System Residual Output = 1
  Steady State Convergence Tolerance = 1.0e-05
  Stabilize = True
  Nonlinear System Convergence Tolerance = 1.0e-05
  Nonlinear System Max Iterations = 1
  Nonlinear System Newton After Iterations = 3
  Nonlinear System Newton After Tolerance = 1.0e-02
  Nonlinear System Relaxation Factor = 1.0
End

Equation 1
  Name = "Heat Equation"
  Active Solvers(1) = 1
End

Material 1
  Name = "Copper"
  Heat Conductivity = 401.0
  Heat Capacity = 385.0
  Density = 8960.0
End

Body Force 1
  Name = "Heat Source"
  Heat Source = 0.01
End

Boundary Condition 1
  Name = "Boundaries"
  Target Boundaries(1) = 1
  Temperature = 293.0
End
SIF_EOF
}

test_binaries() {
    local missing=""
    command -v ElmerSolver >/dev/null 2>&1 || missing="ElmerSolver"
    command -v ElmerGrid >/dev/null 2>&1 || missing="${missing:+${missing}, }ElmerGrid"
    if [ -n "${missing}" ]; then
        printf 'FAIL: binary not found on PATH: %s\n' "${missing}" >&2
        return 1
    fi
    printf 'PASS: ElmerSolver and ElmerGrid available on PATH\n'
}

test_elmergrid_mesh() {
    local dir="${WORKDIR}/mesh"
    local stdout_file stderr_file rc
    mkdir -p "${dir}"
    write_grd "${dir}"
    stdout_file="${dir}/grid.stdout"
    stderr_file="${dir}/grid.stderr"

    if ! ( cd "${dir}" && ElmerGrid 1 2 square.grd >"${stdout_file}" 2>"${stderr_file}" ); then
        rc=$?
        printf 'FAIL: ElmerGrid 1 2 square.grd exited %s\n' "${rc}" >&2
        tail -n 20 "${stderr_file}" >&2 2>/dev/null || true
        tail -n 20 "${stdout_file}" >&2 2>/dev/null || true
        return 1
    fi

    local f
    for f in mesh.header mesh.nodes mesh.elements mesh.boundary; do
        if [ ! -s "${dir}/square/${f}" ]; then
            printf 'FAIL: ElmerGrid did not produce square/%s\n' "${f}" >&2
            return 1
        fi
    done

    printf 'PASS: ElmerGrid generated a valid Elmer mesh (square/)\n'
}

test_heat_simulation() {
    local dir="${WORKDIR}/sim"
    local stdout_file stderr_file rc out
    mkdir -p "${dir}"
    write_grd "${dir}"
    write_sif "${dir}"
    stdout_file="${dir}/solver.stdout"
    stderr_file="${dir}/solver.stderr"

    if ! ( cd "${dir}" && ElmerGrid 1 2 square.grd >/dev/null 2>&1 ); then
        printf 'FAIL: mesh generation failed for heat simulation\n' >&2
        return 1
    fi

    if ( cd "${dir}" && ElmerSolver case.sif >"${stdout_file}" 2>"${stderr_file}" ); then
        :
    else
        rc=$?
        printf 'FAIL: ElmerSolver exited %s\n' "${rc}" >&2
        tail -n 30 "${stderr_file}" >&2 2>/dev/null || true
        tail -n 30 "${stdout_file}" >&2 2>/dev/null || true
        return 1
    fi

    out="$(<"${stdout_file}")"
    if [[ "${out}" != *"ELMER SOLVER FINISHED AT:"* ]]; then
        printf 'FAIL: solver did not report normal completion\n' >&2
        tail -n 30 "${stdout_file}" >&2 2>/dev/null || true
        return 1
    fi

    printf 'PASS: steady heat-conduction simulation solved to completion\n'
}

main() {
    local failures=0
    test_binaries       || failures=$((failures + 1))
    test_elmergrid_mesh || failures=$((failures + 1))
    test_heat_simulation || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi

    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"