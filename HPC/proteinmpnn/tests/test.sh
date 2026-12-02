#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# ProteinMPNN is cloned into /opt/ProteinMPNN (see Dockerfile WORKDIR and
# `git clone -b v${VERSION}`).  It is a batch/CLI tool: PDB structures are
# parsed to jsonl and then `protein_mpnn_run.py` runs the trained model to
# design sequences.  The source version is expressed only by the upstream git
# tag, so the version assertion reads it back from the cloned repository.
APP_DIR="/opt/ProteinMPNN"
SRC_PDB="${APP_DIR}/inputs/PDB_monomers/pdbs/5L33.pdb"

WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/proteinmpnn-test.XXXXXX")"
trap 'rm -rf "${WORKDIR}"' EXIT

test_version() {
    local out rc

    if ! command -v git >/dev/null 2>&1; then
        echo "FAIL: git is not available in PATH"
        return 1
    fi

    if out="$(git -C "${APP_DIR}" describe --tags --exact-match HEAD 2>&1)"; then
        :
    else
        rc=$?
        echo "FAIL: git describe exited ${rc}: ${out}"
        return 1
    fi

    if [ "${out}" != "v${EXPECTED_VERSION}" ]; then
        echo "FAIL: expected source tag v${EXPECTED_VERSION}, got '${out}'"
        return 1
    fi

    echo "PASS: exact source tag: ${out}"
}

test_parse_pdb() {
    local out rc jsonl

    jsonl="${WORKDIR}/parsed_pdbs.jsonl"
    mkdir -p "${WORKDIR}/pdbs"
    cp "${SRC_PDB}" "${WORKDIR}/pdbs/"

    if out="$(python3 "${APP_DIR}/helper_scripts/parse_multiple_chains.py" \
            --input_path "${WORKDIR}/pdbs/" \
            --output_path "${jsonl}" 2>&1)"; then
        :
    else
        rc=$?
        echo "FAIL: parse_multiple_chains.py exited ${rc}"
        printf '%s\n' "${out}" | tail -n 20 >&2
        return 1
    fi

    if [ ! -s "${jsonl}" ]; then
        echo "FAIL: parsed jsonl is missing or empty"
        return 1
    fi
    if ! grep -q '"name": "5L33"' "${jsonl}"; then
        echo "FAIL: parsed jsonl does not contain PDB 5L33"
        return 1
    fi

    echo "PASS: PDB 5L33 parsed to jsonl"
}

test_design_sequences() {
    local out rc fa

    fa="${WORKDIR}/outputs/seqs/5L33.fa"

    if out="$(python3 "${APP_DIR}/protein_mpnn_run.py" \
            --jsonl_path "${WORKDIR}/parsed_pdbs.jsonl" \
            --out_folder "${WORKDIR}/outputs" \
            --num_seq_per_target 2 \
            --sampling_temp "0.1" \
            --seed 37 \
            --batch_size 1 2>&1)"; then
        :
    else
        rc=$?
        echo "FAIL: protein_mpnn_run.py exited ${rc}"
        printf '%s\n' "${out}" | tail -n 20 >&2
        return 1
    fi

    if [ ! -s "${fa}" ]; then
        echo "FAIL: designed sequence file missing or empty: ${fa}"
        return 1
    fi
    if ! grep -q '^>5L33,' "${fa}"; then
        echo "FAIL: FASTA missing native header for 5L33"
        return 1
    fi
    if ! grep -q 'model_name=v_48_020' "${fa}"; then
        echo "FAIL: FASTA missing model_name=v_48_020"
        return 1
    fi
    if ! grep -q '>T=0.1, sample=2,' "${fa}"; then
        echo "FAIL: FASTA missing expected sampled sequences"
        return 1
    fi

    echo "PASS: ProteinMPNN designed 2 sequences for 5L33 (model v_48_020)"
}

main() {
    local failures=0

    test_version         || failures=$((failures + 1))
    test_parse_pdb       || failures=$((failures + 1))
    test_design_sequences || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"