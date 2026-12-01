#!/bin/bash
# KunpengTest: version-evidence=upstream

# RFdiffusion has no --version flag, and its setup.py metadata is pinned to
# version='1.0.0' even at upstream tag v1.1.0 (RosettaCommons/RFdiffusion
# setup.py), so no in-image semantic version matches the image tag. Hence
# EXPECTED_VERSION is intentionally not asserted here; the pipeline verifies it
# against the upstream git tag (v<version>) / commit used by the Dockerfile's
# `git clone --branch v${VERSION}`.
: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# This image ships the RFdiffusion Python package (editable install from
# /opt/RFdiffusion) but, per README/doc, does NOT bundle model weights. The
# heavy inference path (rfdiffusion.inference -> SE3Transformer -> dgl) is
# therefore not exercised; instead we validate the installed environment and
# the pure-Python/torch geometry + PDB-writing code that run_inference.py uses.
PY=python3
WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/rfdiffusion-test.XXXXXX")"
export WORKDIR
trap 'rm -rf "${WORKDIR}"' EXIT

test_import() {
    local out rc
    out="$("${PY}" - 2>&1 <<'PYEOF'
import torch, numpy, scipy, hydra, omegaconf
import rfdiffusion, se3_transformer
path = rfdiffusion.__file__
assert "/opt/RFdiffusion" in path, "rfdiffusion is not the /opt/RFdiffusion editable install: %s" % path
assert isinstance(torch.__version__, str) and torch.__version__, "torch has no version string"
print("IMPORT_OK path=%s torch=%s" % (path, torch.__version__))
PYEOF
)"
    rc=$?
    if [ "${rc}" -ne 0 ] || ! printf '%s' "${out}" | grep -q 'IMPORT_OK'; then
        printf '%s\n' "${out}" >&2
        printf 'FAIL: rfdiffusion import environment\n'
        return 1
    fi
    printf 'PASS: rfdiffusion editable install (/opt/RFdiffusion) + torch/numpy/scipy/hydra/omegaconf/se3_transformer import\n'
}

test_residue_mapping() {
    local out rc
    out="$("${PY}" - 2>&1 <<'PYEOF'
from rfdiffusion import chemical
assert chemical.aa2num["ALA"] == 0, chemical.aa2num["ALA"]
assert chemical.aa2num["GLY"] == 7, chemical.aa2num["GLY"]
assert chemical.aa2num["VAL"] == 19, chemical.aa2num["VAL"]
assert len(chemical.num2aa) == 22, len(chemical.num2aa)
s = chemical.seq2chars([0, 7, 19])
assert s == "AGV", "seq2chars([0,7,19]) = %r" % s
print("CHEM_OK seq2chars([0,7,19])=%s" % s)
PYEOF
)"
    rc=$?
    if [ "${rc}" -ne 0 ] || ! printf '%s' "${out}" | grep -q 'CHEM_OK'; then
        printf '%s\n' "${out}" >&2
        printf 'FAIL: rfdiffusion residue mapping (aa2num/seq2chars)\n'
        return 1
    fi
    printf 'PASS: rfdiffusion residue mapping (aa2num ALA=0 GLY=7 VAL=19, seq2chars [0,7,19]=AGV)\n'
}

test_geometry() {
    local out rc
    out="$("${PY}" - 2>&1 <<'PYEOF'
import torch
from rfdiffusion import util
N  = torch.tensor([[[1.0, 0.0, 0.0]]])
Ca = torch.tensor([[[0.0, 0.0, 0.0]]])
C  = torch.tensor([[[0.0, 1.0, 0.0]]])
R, _ = util.rigid_from_3_points(N, Ca, C)
R3 = R[0, 0]
assert torch.allclose(R3 @ R3.t(), torch.eye(3), atol=1e-4), "R not orthonormal"
d = float(torch.det(R3))
assert abs(d - 1.0) < 1e-4, "det(R) = %s" % d
Cb = util.generate_Cbeta(N, Ca, C)
assert list(Cb.shape) == [1, 1, 3], list(Cb.shape)
assert bool(torch.isfinite(Cb).all()), "Cb not finite"
print("GEOM_OK det=%.4f Cb=%s" % (d, [round(float(x), 3) for x in Cb[0, 0]]))
PYEOF
)"
    rc=$?
    if [ "${rc}" -ne 0 ] || ! printf '%s' "${out}" | grep -q 'GEOM_OK'; then
        printf '%s\n' "${out}" >&2
        printf 'FAIL: rfdiffusion backbone geometry (rigid_from_3_points / generate_Cbeta)\n'
        return 1
    fi
    printf 'PASS: rigid_from_3_points yields orthonormal frame (det=1) and generate_Cbeta yields finite Cb\n'
}

test_writepdb() {
    local out rc
    out="$("${PY}" - 2>&1 <<'PYEOF'
import os, torch
from rfdiffusion import util
out_path = os.path.join(os.environ["WORKDIR"], "design.pdb")
seq = torch.tensor([0, 7])  # ALA, GLY
atoms = torch.zeros(2, 4, 3)
for i in range(2):
    atoms[i, 0] = torch.tensor([-0.5272, 1.3593, 0.0])
    atoms[i, 1] = torch.tensor([0.0, 0.0, 0.0])
    atoms[i, 2] = torch.tensor([1.5233, 0.0, 0.0])
    atoms[i, 3] = torch.tensor([0.6303, 1.0574, 0.0])
util.writepdb(out_path, atoms, seq)
text = open(out_path).read()
n_atom = sum(1 for l in text.splitlines() if l.startswith("ATOM"))
assert n_atom == 8, "expected 8 ATOM records, got %d" % n_atom
assert "ALA" in text and "GLY" in text, "missing residue names"
assert "CA" in text, "missing CA atom records"
print("PDB_OK atom_records=%d" % n_atom)
PYEOF
)"
    rc=$?
    if [ "${rc}" -ne 0 ] || ! printf '%s' "${out}" | grep -q 'PDB_OK'; then
        printf '%s\n' "${out}" >&2
        printf 'FAIL: rfdiffusion writepdb PDB output\n'
        return 1
    fi
    printf 'PASS: writepdb emits well-formed ATOM records for ALA/GLY (N,CA,C,O)\n'
}

main() {
    local failures=0

    test_import          || failures=$((failures + 1))
    test_residue_mapping || failures=$((failures + 1))
    test_geometry        || failures=$((failures + 1))
    test_writepdb        || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"
