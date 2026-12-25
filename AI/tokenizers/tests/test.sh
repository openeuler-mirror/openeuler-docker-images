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

from tokenizers import Tokenizer, models, pre_tokenizers

vocab = {
    "[UNK]": 0,
    "Hello": 1,
    "world": 2,
    "openEuler": 3,
    "24.03-lts-sp4": 4,
    "tokenizers": 5,
    "你好": 6,
}

text = "Hello tokenizers openEuler 24.03-lts-sp4 你好 world"

tokenizer = Tokenizer(models.WordLevel(vocab=vocab, unk_token="[UNK]"))
tokenizer.pre_tokenizer = pre_tokenizers.WhitespaceSplit()
compiled = tokenizer.compile()

encoding = compiled.encode(text)
tokens = compiled.tokenize(text)
if not tokens or not encoding.ids:
    raise SystemExit("encode returned empty tokens or ids")
if len(tokens) != len(encoding.ids):
    raise SystemExit(
        f"tokens/ids length mismatch: {len(tokens)} != {len(encoding.ids)}"
    )
if any(token == "[UNK]" for token in tokens):
    raise SystemExit(f"unexpected unknown token in tokens: {tokens}")

decoded = compiled.decode(encoding.ids, skip_special_tokens=True)
if decoded != text:
    raise SystemExit(f"decode roundtrip mismatch: expected={text!r} actual={decoded!r}")

batch = compiled.encode_batch([text, "openEuler tokenizers"])
if len(batch) != 2 or batch[0].ids != encoding.ids:
    raise SystemExit(f"batch encode mismatch: {[b.ids for b in batch]}")

with tempfile.TemporaryDirectory(prefix="tokenizers-test-") as tmpdir:
    path = os.path.join(tmpdir, "tokenizer.json")
    tokenizer.save(path)
    if not os.path.isfile(path) or os.path.getsize(path) == 0:
        raise SystemExit(f"save did not create a non-empty file: {path}")

    loaded = Tokenizer.from_file(path)
    reloaded = loaded.compile()
    reloaded_encoding = reloaded.encode(text)
    if reloaded_encoding.ids != encoding.ids:
        raise SystemExit(
            f"reloaded tokenizer ids mismatch: {reloaded_encoding.ids} != {encoding.ids}"
        )
    reloaded_decoded = reloaded.decode(reloaded_encoding.ids, skip_special_tokens=True)
    if reloaded_decoded != text:
        raise SystemExit(
            f"reloaded tokenizer decode mismatch: expected={text!r} actual={reloaded_decoded!r}"
        )

    from_str = Tokenizer.from_str(tokenizer.to_str()).compile()
    if from_str.encode(text).ids != encoding.ids:
        raise SystemExit("from_str roundtrip produced different token ids")

print(
    "PASS: WordLevel tokenize -> encode -> decode roundtrip, batch encode, and save/load "
    f"(tokens={len(tokens)})"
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
