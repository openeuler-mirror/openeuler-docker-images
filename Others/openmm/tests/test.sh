#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_version() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in image\n' >&2
        return 1
    fi

    if output="$(python3 -c 'from openmm import Platform; print(Platform.getOpenMMVersion())' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: OpenMM version query exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: OpenMM version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact OpenMM version: %s\n' "${output}"
}

test_harmonic_bond_energy() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
from openmm import Platform, System, HarmonicBondForce, Context, VerletIntegrator, Vec3
from openmm.unit import kilojoules_per_mole, nanometer

system = System()
system.addParticle(1.0)
system.addParticle(1.0)

bond = HarmonicBondForce()
system.addForce(bond)
bond.addBond(0, 1, 0.1, 1000.0)

integrator = VerletIntegrator(0.001)
platform = Platform.getPlatformByName("Reference")
context = Context(system, integrator, platform)
context.setPositions([Vec3(0.0, 0.0, 0.0), Vec3(0.2, 0.0, 0.0)])

state = context.getState(getEnergy=True, getForces=True)
energy = state.getPotentialEnergy().value_in_unit(kilojoules_per_mole)
forces = state.getForces().value_in_unit(kilojoules_per_mole / nanometer)

expected_energy = 0.5 * 1000.0 * (0.2 - 0.1) ** 2
expected_force = 1000.0 * (0.2 - 0.1)

if abs(energy - expected_energy) > 1e-9:
    raise SystemExit("energy mismatch: expected=%r actual=%r" % (expected_energy, energy))
if abs(abs(forces[0][0]) - expected_force) > 1e-9:
    raise SystemExit("force mismatch: expected=%r actual=%r" % (expected_force, forces[0][0]))
if abs(forces[0][0] + forces[1][0]) > 1e-9:
    raise SystemExit("net force is not zero: %r" % (forces[0][0] + forces[1][0],))

print("energy=%.9f" % energy)
print("force_magnitude=%.9f" % abs(forces[0][0]))
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: OpenMM energy calculation exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != $'energy=5.000000000\nforce_magnitude=100.000000000' ]]; then
        printf 'FAIL: OpenMM harmonic bond result mismatch: actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: Reference platform harmonic bond energy and force match analytic values\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_harmonic_bond_energy; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
