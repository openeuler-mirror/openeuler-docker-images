#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_DIR="/opt/Engram"
DEMO_FILE="${APP_DIR}/engram_demo_v1.py"
README_FILE="${APP_DIR}/README.md"

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

expected_source_sha256() {
    case "$1" in
        7299a05)
            printf '%s\n' "41aa2771f2398bd220f946d63db9d4e42919af2fdcdda1858c540e715eb9bcbd"
            ;;
        *)
            return 1
            ;;
    esac
}

expected_readme_sha256() {
    case "$1" in
        7299a05)
            printf '%s\n' "add722a04bae899360017a6e12a8fac3e93135857e20325e464a2b586dbefda8"
            ;;
        *)
            return 1
            ;;
    esac
}

test_source_revision() {
    local expected_demo expected_readme actual_demo actual_readme

    if ! command -v python3 >/dev/null 2>&1; then
        fail "python3 is not available on PATH"
        return 1
    fi
    if [[ ! -f "${DEMO_FILE}" ]]; then
        fail "upstream demo source not found: ${DEMO_FILE}"
        return 1
    fi
    if [[ ! -f "${README_FILE}" ]]; then
        fail "upstream README not found: ${README_FILE}"
        return 1
    fi

    if ! expected_demo="$(expected_source_sha256 "${EXPECTED_VERSION}")"; then
        fail "no verified upstream revision fingerprint for Engram <${EXPECTED_VERSION}>"
        return 1
    fi
    if ! expected_readme="$(expected_readme_sha256 "${EXPECTED_VERSION}")"; then
        fail "no verified upstream README fingerprint for Engram <${EXPECTED_VERSION}>"
        return 1
    fi

    actual_demo="$(sha256sum "${DEMO_FILE}")"
    actual_demo="${actual_demo%% *}"
    if [[ "${actual_demo}" != "${expected_demo}" ]]; then
        fail "engram_demo_v1.py fingerprint mismatch: expected=<${expected_demo}> actual=<${actual_demo}>"
        return 1
    fi

    actual_readme="$(sha256sum "${README_FILE}")"
    actual_readme="${actual_readme%% *}"
    if [[ "${actual_readme}" != "${expected_readme}" ]]; then
        fail "README.md fingerprint mismatch: expected=<${expected_readme}> actual=<${actual_readme}>"
        return 1
    fi

    printf 'PASS: exact upstream source revision: %s\n' "${EXPECTED_VERSION}"
}

test_core_engram_forward() {
    local output rc

    if output="$(python3 - <<'PY'
import sys

import numpy as np
import torch

sys.path.insert(0, "/opt/Engram")
import engram_demo_v1 as demo

TOKENS = [
    "[PAD]",
    "only",
    "alexander",
    "the",
    "great",
    "could",
    "tame",
    "horse",
    "bucephalus",
    "and",
    "more",
    "words",
    "here",
    "for",
    "ngram",
    "hashing",
]


class FakeTokenizer:
    def __len__(self):
        return len(TOKENS)

    def decode(self, ids, skip_special_tokens=False):
        return "".join(TOKENS[int(tid)] for tid in ids)

    def convert_ids_to_tokens(self, tid):
        return TOKENS[int(tid)]


class FakeAutoTokenizer:
    @classmethod
    def from_pretrained(cls, *args, **kwargs):
        return FakeTokenizer()


demo.AutoTokenizer = FakeAutoTokenizer

demo.engram_cfg.tokenizer_name_or_path = "local/engram-test-tokenizer"
demo.engram_cfg.engram_vocab_size = [64, 64]
demo.engram_cfg.max_ngram_size = 3
demo.engram_cfg.n_embed_per_ngram = 32
demo.engram_cfg.n_head_per_ngram = 8
demo.engram_cfg.layer_ids = [1]
demo.engram_cfg.pad_id = 0
demo.engram_cfg.seed = 0
demo.engram_cfg.kernel_size = 4
demo.backbone_config.hidden_size = 32
demo.backbone_config.hc_mult = 4

input_ids = np.array(
    [
        [1, 2, 3, 4, 5, 6, 7, 8],
        [3, 4, 1, 2, 9, 10, 11, 12],
    ],
    dtype=np.int64,
)

engram = demo.Engram(layer_id=1)

hashes = engram.hash_mapping.hash(input_ids)
if set(hashes.keys()) != {1}:
    raise SystemExit(f"unexpected hash layers: {sorted(hashes.keys())}")
layer_hashes = hashes[1]
expected_hash_shape = (
    input_ids.shape[0],
    input_ids.shape[1],
    (demo.engram_cfg.max_ngram_size - 1) * demo.engram_cfg.n_head_per_ngram,
)
if layer_hashes.shape != expected_hash_shape:
    raise SystemExit(
        f"ngram hash shape mismatch: {layer_hashes.shape} != {expected_hash_shape}"
    )
if layer_hashes.dtype != np.int64:
    raise SystemExit(f"ngram hash dtype mismatch: {layer_hashes.dtype}")

repeated_hashes = engram.hash_mapping.hash(input_ids)[1]
if not np.array_equal(layer_hashes, repeated_hashes):
    raise SystemExit("ngram hashing is not deterministic for identical input")

head_vocab_sizes = [
    size
    for ngram_sizes in engram.hash_mapping.vocab_size_across_layers[1]
    for size in ngram_sizes
]
for head_index, vocab_size in enumerate(head_vocab_sizes):
    head_values = layer_hashes[:, :, head_index]
    if head_values.min() < 0 or head_values.max() >= vocab_size:
        raise SystemExit(
            f"hash out of range for head {head_index}: vocab={vocab_size} "
            f"range=({head_values.min()}, {head_values.max()})"
        )

torch.manual_seed(0)
hidden_states = torch.randn(
    input_ids.shape[0],
    input_ids.shape[1],
    demo.backbone_config.hc_mult,
    demo.backbone_config.hidden_size,
)
output = engram(hidden_states=hidden_states, input_ids=input_ids)
if tuple(output.shape) != tuple(hidden_states.shape):
    raise SystemExit(
        f"Engram forward output shape mismatch: {tuple(output.shape)} != {tuple(hidden_states.shape)}"
    )
if not torch.isfinite(output).all():
    raise SystemExit("Engram forward output contains non-finite values")
if output.abs().sum().item() == 0.0:
    raise SystemExit("Engram forward output is all zeros")
if torch.allclose(output, hidden_states):
    raise SystemExit("Engram forward output is identical to input hidden states")

print(
    "PASS: Engram NgramHashMapping and forward "
    f"(hash_shape={tuple(layer_hashes.shape)}, output_shape={tuple(output.shape)})"
)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: core Engram functional test exited %s\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    printf '%s\n' "${output}"
}

main() {
    local failures=0

    if ! test_source_revision; then
        failures=$((failures + 1))
    fi
    if ! test_core_engram_forward; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
