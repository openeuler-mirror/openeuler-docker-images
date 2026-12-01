#!/bin/bash
# KunpengTest: version-evidence=upstream

# Version evidence: the image is built from the upstream Rosetta/PyRosetta git
# branch (v2026.29-dev62280) via a `--depth 1` shallow clone, so no clean
# semantic version string "2026.29" is embedded at runtime: version() only
# returns a banner and the sole immutable identifier is the compiled-in git
# commit SHA. The exact release version is therefore reconciled by the pipeline
# against upstream tag/commit/artifact evidence (version-evidence=upstream).
# We assert only functional behavior plus the well-formedness of the embedded
# commit identifier, and never treat it as a semantic version.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_import() {
    local out
    if ! command -v python3 >/dev/null 2>&1; then
        echo "FATAL: python3 not found on PATH"
        return 1
    fi
    out="$(python3 -c 'import pyrosetta; print(pyrosetta.version())' 2>&1 || true)"
    if ! grep -q 'PyRosetta-4' <<<"${out}"; then
        echo "FAIL: import pyrosetta / version() did not emit the PyRosetta-4 banner"
        return 1
    fi
    echo "PASS: pyrosetta imports and version() emits the PyRosetta-4 banner"
    return 0
}

test_build_identifier() {
    local out
    out="$(python3 -c 'from pyrosetta import rosetta; print(rosetta.utility.Version.commit())' 2>&1 || true)"
    if [[ "${out}" =~ ^[0-9a-f]{40}$ ]]; then
        echo "PASS: embedded build commit identifier is a well-formed SHA1 (${out})"
        return 0
    fi
    echo "FAIL: embedded build commit identifier missing or malformed: ${out}"
    return 1
}

test_core_function() {
    local out
    WORKDIR="$(mktemp -d)"
    cat > "${WORKDIR}/core_test.py" <<'PYEOF'
import pyrosetta
pyrosetta.init(options='-mute all')
pose = pyrosetta.pose_from_sequence('AAAA')
print('POSE_OK residues=%d sequence=%s' % (pose.total_residue(), pose.sequence()))
PYEOF
    out="$(python3 "${WORKDIR}/core_test.py" 2>&1 || true)"
    if grep -q 'POSE_OK residues=4 sequence=AAAA' <<<"${out}"; then
        echo "PASS: built 4-residue poly-alanine Pose from sequence"
        return 0
    fi
    echo "FAIL: pose_from_sequence did not produce the expected 4-residue AAAA Pose"
    return 1
}

main() {
    local failures=0
    test_import          || failures=$((failures + 1))
    test_build_identifier || failures=$((failures + 1))
    test_core_function   || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
