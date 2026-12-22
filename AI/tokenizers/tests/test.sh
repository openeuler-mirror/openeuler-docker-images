#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON="python3"

require_python() {
    if ! command -v "${PYTHON}" >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in PATH\n' >&2
        return 1
    fi
    printf 'PASS: python3 available at %s\n' "$(command -v "${PYTHON}")"
}

test_version() {
    local output rc

    if output="$("${PYTHON}" -c 'import tokenizers; print(tokenizers.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: tokenizers version lookup exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: tokenizers version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact tokenizers version: %s\n' "${output}"
}

test_core_tokenization() {
    local output rc

    if output="$("${PYTHON}" - <<'PY'
import os
import tempfile

from tokenizers import Tokenizer, decoders, models, pre_tokenizers, processors, trainers

corpus = [
    "The quick brown fox jumps over the lazy dog.",
    "Pack my box with five dozen liquor jugs.",
    "How vexingly quick daft zebras jump!",
    "Sphinx of black quartz, judge my vow.",
    "The five boxing wizards jump quickly.",
    "OpenEuler tokenizers training corpus with repeated words words words.",
]

with tempfile.TemporaryDirectory(prefix="tokenizers-test-") as tmpdir:
    corpus_path = os.path.join(tmpdir, "corpus.txt")
    with open(corpus_path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(corpus) + "\n")

    tokenizer = Tokenizer(models.BPE())
    tokenizer.pre_tokenizer = pre_tokenizers.ByteLevel(add_prefix_space=False)
    tokenizer.decoder = decoders.ByteLevel()
    tokenizer.post_processor = processors.ByteLevel(trim_offsets=True)

    trainer = trainers.BpeTrainer(
        vocab_size=300,
        min_frequency=1,
        show_progress=False,
        initial_alphabet=pre_tokenizers.ByteLevel.alphabet(),
    )
    tokenizer.train([corpus_path], trainer=trainer)

    text = "Hello, tokenizers! openEuler 24.03-lts-sp4 你好"
    encoding = tokenizer.encode(text)
    if not encoding.tokens or not encoding.ids:
        raise SystemExit("encode returned empty tokens or ids")
    if len(encoding.tokens) != len(encoding.ids):
        raise SystemExit(
            f"tokens/ids length mismatch: {len(encoding.tokens)} != {len(encoding.ids)}"
        )

    decoded = tokenizer.decode(encoding.ids, skip_special_tokens=True)
    if decoded != text:
        raise SystemExit(f"decode roundtrip mismatch: expected={text!r} actual={decoded!r}")

    path = os.path.join(tmpdir, "tokenizer.json")
    tokenizer.save(path)
    if not os.path.isfile(path) or os.path.getsize(path) == 0:
        raise SystemExit(f"save did not create a non-empty file: {path}")

    loaded = Tokenizer.from_file(path)
    reloaded_encoding = loaded.encode(text)
    if reloaded_encoding.ids != encoding.ids:
        raise SystemExit(
            f"reloaded tokenizer ids mismatch: {reloaded_encoding.ids} != {encoding.ids}"
        )
    reloaded_decoded = loaded.decode(reloaded_encoding.ids, skip_special_tokens=True)
    if reloaded_decoded != text:
        raise SystemExit(
            f"reloaded tokenizer decode mismatch: expected={text!r} actual={reloaded_decoded!r}"
        )

print(
    "PASS: BPE train -> encode -> decode roundtrip and save/load "
    f"(tokens={len(encoding.tokens)})"
)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: core tokenization exited %s\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    printf '%s\n' "${output}"
}

main() {
    local failures=0

    if ! require_python; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_tokenization; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
