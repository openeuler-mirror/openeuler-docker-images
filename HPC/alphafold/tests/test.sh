#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

ALPHAFOLD_DIR="/app/alphafold"

test_entrypoint_cli() {
    local output rc flag

    output="$(/app/run_alphafold.sh --help 2>&1)"
    rc=$?
    if (( rc != 0 && rc != 1 )); then
        printf 'FAIL: AlphaFold entrypoint --help exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    for flag in --fasta_paths --data_dir --output_dir; do
        if [[ "${output}" != *"${flag}"* ]]; then
            printf 'FAIL: AlphaFold CLI help is missing flag %s: %s\n' \
                "${flag}" "${output}" >&2
            return 1
        fi
    done

    printf 'PASS: AlphaFold entrypoint CLI exposes required prediction flags\n'
}

test_protein_pdb_roundtrip() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
import sys
sys.path.insert(0, "/app/alphafold")
from alphafold.common import protein, residue_constants

with open("/app/alphafold/alphafold/common/testdata/2rbg.pdb") as f:
    pdb_string = f.read()

prot = protein.from_pdb_string(pdb_string)
assert prot.aatype.shape[0] == 564, prot.aatype.shape
assert prot.atom_positions.shape[1] == residue_constants.atom_type_num
assert len(set(prot.chain_index.tolist())) == 2
assert int(prot.residue_index[0]) == 3
assert residue_constants.restypes[int(prot.aatype[0])] == "Y"

reconstructed = protein.to_pdb(prot)
assert all(len(line) == 80 for line in reconstructed.splitlines())

prot2 = protein.from_pdb_string(reconstructed)
assert (prot2.aatype == prot.aatype).all()
assert (prot2.atom_mask == prot.atom_mask).all()
assert (prot2.residue_index == prot.residue_index).all()
assert (prot2.chain_index == prot.chain_index).all()
assert abs(prot2.atom_positions - prot.atom_positions).max() < 1e-3
print("PROTEIN_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: AlphaFold protein PDB round-trip check exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"PROTEIN_OK"* ]]; then
        printf 'FAIL: AlphaFold protein PDB check did not complete: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: AlphaFold parses 2rbg PDB and round-trips protein structure\n'
}

test_fasta_and_msa_parsers() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
import sys
sys.path.insert(0, "/app/alphafold")
from alphafold.data import parsers

fasta = ">sp|P1|TEST first protein\nMKTAYIAKQR\nQISFVKSHFS\n>second\nACDEFG\n"
seqs, descs = parsers.parse_fasta(fasta)
assert list(seqs) == ["MKTAYIAKQRQISFVKSHFS", "ACDEFG"], seqs
assert list(descs) == ["sp|P1|TEST first protein", "second"], descs

msa = parsers.parse_a3m(">q\nACDE\n>h1\nACxDE\n>h2\nACDE\n")
assert list(msa.sequences) == ["ACDE", "ACDE", "ACDE"], msa.sequences
assert list(msa.deletion_matrix[1]) == [0, 0, 1, 0], msa.deletion_matrix
assert list(msa.deletion_matrix[2]) == [0, 0, 0, 0], msa.deletion_matrix

sto = "# STOCKHOLM 1.0\nq ACDE\nh1 A-DE\n//\n"
sto_msa = parsers.parse_stockholm(sto)
assert list(sto_msa.sequences) == ["ACDE", "A-DE"], sto_msa.sequences
assert list(sto_msa.descriptions) == ["q", "h1"], sto_msa.descriptions
print("PARSERS_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: AlphaFold FASTA/MSA parser check exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"PARSERS_OK"* ]]; then
        printf 'FAIL: AlphaFold FASTA/MSA parser check did not complete: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: AlphaFold FASTA, A3M and Stockholm parsers produce expected data\n'
}

test_model_config() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
import sys
sys.path.insert(0, "/app/alphafold")
from alphafold.model import config

assert config.MODEL_PRESETS["monomer"] == (
    "model_1", "model_2", "model_3", "model_4", "model_5")
assert config.MODEL_PRESETS["multimer"] == (
    "model_1_multimer_v3", "model_2_multimer_v3", "model_3_multimer_v3",
    "model_4_multimer_v3", "model_5_multimer_v3")

cfg1 = config.model_config("model_1")
assert cfg1.data.common.max_extra_msa == 5120
assert cfg1.data.common.num_recycle == 3
assert cfg1.model.embeddings_and_evoformer.template.enabled is True

cfg5 = config.model_config("model_5")
assert cfg5.data.common.max_extra_msa == 1024
print("CONFIG_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: AlphaFold model config check exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"CONFIG_OK"* ]]; then
        printf 'FAIL: AlphaFold model config check did not complete: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: AlphaFold model presets and model config values are correct\n'
}

test_kalign_alignment() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
import sys
sys.path.insert(0, "/app/alphafold")
from alphafold.data import parsers
from alphafold.data.tools import kalign

query = "ACDEFGHIKLMNPQRSTVWY"
variant = "ACDEFGHIKLNPQRSTVWY"
runner = kalign.Kalign(binary_path="/opt/kalign/bin/kalign")
a3m = runner.align([query, variant])
seqs, _ = parsers.parse_fasta(a3m)
assert len(seqs) == 2, seqs
by_ungapped = {seq.replace("-", ""): seq for seq in seqs}
assert set(by_ungapped) == {query, variant}, seqs
assert by_ungapped[query] == query, by_ungapped[query]
assert by_ungapped[variant] == "ACDEFGHIKL-NPQRSTVWY", by_ungapped[variant]
print("KALIGN_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: AlphaFold Kalign alignment check exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"KALIGN_OK"* ]]; then
        printf 'FAIL: AlphaFold Kalign alignment check did not complete: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: AlphaFold Kalign wrapper aligns sequences with bundled Kalign\n'
}

test_hmmbuild_profile() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
import re
import sys
sys.path.insert(0, "/app/alphafold")
from alphafold.data.tools import hmmbuild

runner = hmmbuild.Hmmbuild(binary_path="/opt/hmmer/bin/hmmbuild")
hmm = runner.build_profile_from_a3m(">query\nACDEFGHIKLMNPQRSTVWY\n")
assert "HMMER3" in hmm, hmm[:200]
assert re.search(r"^NAME\s+query\s*$", hmm, re.M), hmm[:300]
assert re.search(r"^LENG\s+20\s*$", hmm, re.M), hmm[:300]
assert re.search(r"^ALPH\s+amino\s*$", hmm, re.M), hmm[:300]
print("HMMBUILD_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: AlphaFold HMMER hmmbuild check exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"HMMBUILD_OK"* ]]; then
        printf 'FAIL: AlphaFold HMMER hmmbuild check did not complete: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: AlphaFold HMMER wrapper builds an amino-acid HMM profile\n'
}

test_hhsuite_profile() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
import os
import subprocess
import tempfile

env = os.environ.copy()
env["HHLIB"] = "/opt/hhsuite"
with tempfile.TemporaryDirectory() as tmp:
    inp = os.path.join(tmp, "query.a3m")
    out = os.path.join(tmp, "query.hhm")
    with open(inp, "w") as f:
        f.write(
            ">query\nACDEFGHIKLMNPQRSTVWY\n"
            ">homolog\nACDEFGHIKLMNPQRSAVWY\n"
        )
    proc = subprocess.run(
        ["/opt/hhsuite/bin/hhmake", "-i", inp, "-o", out, "-name", "query"],
        capture_output=True,
        text=True,
        env=env,
        timeout=120,
    )
    assert proc.returncode == 0, proc.stdout + proc.stderr
    with open(out) as f:
        hhm = f.read()

assert hhm.startswith("HHsearch 1.5"), hhm[:200]
assert "NAME  query" in hhm, hhm[:500]
assert "LENG  20 match states" in hhm, hhm[:500]
assert "HMM    " in hhm, hhm[:1000]
assert hhm.rstrip().endswith("//"), hhm[-200:]
print("HHSUITE_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: AlphaFold hh-suite hhmake check exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"HHSUITE_OK"* ]]; then
        printf 'FAIL: AlphaFold hh-suite hhmake check did not complete: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: AlphaFold hh-suite hhmake builds an HHsearch HMM profile\n'
}

main() {
    local failures=0

    if ! test_entrypoint_cli; then
        failures=$((failures + 1))
    fi
    if ! test_protein_pdb_roundtrip; then
        failures=$((failures + 1))
    fi
    if ! test_fasta_and_msa_parsers; then
        failures=$((failures + 1))
    fi
    if ! test_model_config; then
        failures=$((failures + 1))
    fi
    if ! test_kalign_alignment; then
        failures=$((failures + 1))
    fi
    if ! test_hmmbuild_profile; then
        failures=$((failures + 1))
    fi
    if ! test_hhsuite_profile; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
