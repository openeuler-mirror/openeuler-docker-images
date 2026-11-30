#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# DeepSeek-LLM is a Python training/inference environment: the image clones the
# DeepSeek-LLM source tree into ${DEEPSEEK_HOME} and installs the PyTorch stack
# (torch, transformers, tokenizers, accelerate, sentencepiece, protobuf).
# There is no standalone binary or `--version` flag; the project's own Makefile
# exposes its version as the HEAD commit short hash:
#   COMMIT_HASH = $(shell git log -1 --format=%h)
# so the version assertion below reads that same value from the cloned repo.
DEEPSEEK_HOME="${DEEPSEEK_HOME:-/opt/DeepSeek-LLM}"

test_version() {
    local commit

    if ! command -v git >/dev/null 2>&1; then
        printf 'FATAL: git not found on PATH\n' >&2
        return 1
    fi
    if [ ! -d "${DEEPSEEK_HOME}/.git" ]; then
        printf 'FAIL: DeepSeek-LLM repository not found at %s\n' "${DEEPSEEK_HOME}" >&2
        return 1
    fi

    commit="$(git -C "${DEEPSEEK_HOME}" log -1 --format=%h 2>/dev/null || true)"
    if [ -z "${commit}" ]; then
        printf 'FAIL: unable to read commit hash from %s\n' "${DEEPSEEK_HOME}" >&2
        return 1
    fi

    if [ "${commit}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: DeepSeek-LLM commit hash %s matches expected version\n' "${commit}"
        return 0
    fi
    printf 'FAIL: expected DeepSeek-LLM version <%s>, got commit hash <%s>\n' \
        "${EXPECTED_VERSION}" "${commit}" >&2
    return 1
}

test_torch_matmul() {
    local out rc

    out="$(python3 - <<'PY' 2>&1
import sys
try:
    import torch
    a = torch.tensor([[1.0, 2.0], [3.0, 4.0]])
    b = torch.tensor([[5.0, 6.0], [7.0, 8.0]])
    c = torch.matmul(a, b)
    expected = [[19.0, 22.0], [43.0, 50.0]]
    if c.shape != (2, 2) or not torch.allclose(c, torch.tensor(expected)):
        raise RuntimeError("matmul result mismatch: %r" % (c.tolist(),))
    print("TORCH_OK matmul [[19,22],[43,50]] torch=%s" % torch.__version__)
except Exception as e:
    print("TORCH_ERROR %s" % e, file=sys.stderr)
    sys.exit(1)
PY
)"
    rc=$?
    if [ ${rc} -ne 0 ]; then
        printf 'FAIL: PyTorch tensor matmul failed:\n%s\n' "${out}" >&2
        return 1
    fi
    if ! grep -q 'TORCH_OK' <<<"${out}"; then
        printf 'FAIL: PyTorch matmul did not report success\n' >&2
        return 1
    fi
    printf 'PASS: PyTorch CPU tensor matmul produced expected result\n'
}

test_tokenizer_roundtrip() {
    local out rc

    out="$(python3 - <<'PY' 2>&1
import sys
try:
    from tokenizers import Tokenizer, models, trainers, pre_tokenizers, decoders

    # DeepSeek LLM uses the HuggingFace tokenizers library to implement a
    # Byte-level BPE algorithm (see the DeepSeek-LLM README FAQ). Train a tiny
    # byte-level BPE tokenizer on a small corpus and verify a lossless
    # encode -> decode round-trip.
    tok = Tokenizer(models.BPE())
    tok.pre_tokenizer = pre_tokenizers.ByteLevel(add_prefix_space=False)
    tok.decoder = decoders.ByteLevel()
    trainer = trainers.BpeTrainer(
        vocab_size=300, min_frequency=1,
        special_tokens=["<unk>", "<s>", "</s>"],
        show_progress=False,
    )
    corpus = [
        "Hello world",
        "deepseek llm",
        "the quick brown fox jumps over the lazy dog",
        "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789",
    ]
    tok.train_from_iterator(corpus, trainer=trainer)

    text = "Hello deepseek world"
    enc = tok.encode(text)
    dec = tok.decode(enc.ids)
    if dec != text:
        raise RuntimeError("roundtrip mismatch: %r != %r" % (dec, text))
    print("TOKENIZER_OK byte-level BPE roundtrip %r" % text)
except Exception as e:
    print("TOKENIZER_ERROR %s" % e, file=sys.stderr)
    sys.exit(1)
PY
)"
    rc=$?
    if [ ${rc} -ne 0 ]; then
        printf 'FAIL: byte-level BPE tokenizer round-trip failed:\n%s\n' "${out}" >&2
        return 1
    fi
    if ! grep -q 'TOKENIZER_OK' <<<"${out}"; then
        printf 'FAIL: tokenizer round-trip did not report success\n' >&2
        return 1
    fi
    printf 'PASS: DeepSeek byte-level BPE tokenizer encode/decode round-trip\n'
}

main() {
    local failures=0

    test_version           || failures=$((failures + 1))
    test_torch_matmul      || failures=$((failures + 1))
    test_tokenizer_roundtrip || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"
