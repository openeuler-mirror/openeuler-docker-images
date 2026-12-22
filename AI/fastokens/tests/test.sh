#!/bin/bash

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

    if output="$("${PYTHON}" - <<'PY'
import importlib.metadata
import fastokens

version = importlib.metadata.version("fastokens")
assert hasattr(fastokens, "Tokenizer"), "fastokens.Tokenizer is missing"
print(version)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: fastokens version/import check exited %s\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: fastokens version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact fastokens version: %s\n' "${output}"
}

test_tiktoken_tokenization() {
    local output rc

    if output="$("${PYTHON}" - <<'PY'
import base64
import os
import tempfile

from fastokens import Tokenizer

entries = [
    (b"a", 0),
    (b"b", 1),
    (b"c", 2),
    (b" ", 3),
    (b"ab", 4),
    (b"abc", 5),
]

with tempfile.TemporaryDirectory(prefix="fastokens-test-") as tmpdir:
    path = os.path.join(tmpdir, "tiny.model")
    with open(path, "w", encoding="utf-8") as handle:
        for token, rank in entries:
            handle.write(f"{base64.b64encode(token).decode('ascii')} {rank}\n")

    tok = Tokenizer.from_tiktoken(
        path,
        pattern=r"\S+| +",
        special_tokens={"<|end|>": 6},
    )

    assert tok.vocab_size == 7, f"unexpected vocab_size: {tok.vocab_size}"
    assert tok.encode("abc").ids == [5], tok.encode("abc").ids
    assert tok.encode("ab").ids == [4], tok.encode("ab").ids
    assert tok.encode("abab").ids == [4, 4], tok.encode("abab").ids
    assert tok.encode("ab c").ids == [4, 3, 2], tok.encode("ab c").ids

    ids = tok.encode("ab<|end|>c").ids
    assert ids == [4, 6, 2], ids
    assert tok.token_to_id("<|end|>") == 6
    assert tok.id_to_token(6) == "<|end|>"
    assert tok.decode(ids, skip_special_tokens=False) == "ab<|end|>c"
    assert tok.decode(ids, skip_special_tokens=True) == "abc"

    batch = [enc.ids for enc in tok.encode_batch(["abc", "ab c"])]
    assert batch == [[5], [4, 3, 2]], batch

print("PASS: tiktoken encode/decode/batch roundtrip")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: tiktoken tokenization exited %s\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    printf '%s\n' "${output}"
}

test_tokenizer_json() {
    local output rc

    if output="$("${PYTHON}" - <<'PY'
import json

from fastokens import Tokenizer

config = {
    "version": "1.0",
    "added_tokens": [
        {
            "id": 21,
            "content": "<control>",
            "single_word": False,
            "lstrip": False,
            "rstrip": False,
            "normalized": False,
            "special": True,
        }
    ],
    "normalizer": None,
    "pre_tokenizer": {
        "type": "Split",
        "pattern": {"Regex": r"\s+"},
        "behavior": "Removed",
        "invert": False,
    },
    "post_processor": None,
    "decoder": None,
    "model": {
        "type": "BPE",
        "dropout": None,
        "unk_token": "<unk>",
        "continuing_subword_prefix": None,
        "end_of_word_suffix": None,
        "fuse_unk": False,
        "byte_fallback": False,
        "ignore_merges": False,
        "vocab": {
            "<unk>": 0,
            "h": 1,
            "e": 2,
            "l": 3,
            "o": 4,
            "w": 5,
            "r": 6,
            "d": 7,
            "he": 8,
            "ll": 9,
            "hell": 10,
            "hello": 11,
            "wo": 12,
            "wor": 13,
            "worl": 14,
            "world": 15,
            "<": 16,
            "c": 17,
            "n": 18,
            "t": 19,
            ">": 20,
        },
        "merges": [
            ["h", "e"],
            ["l", "l"],
            ["he", "ll"],
            ["hell", "o"],
            ["w", "o"],
            ["wo", "r"],
            ["wor", "l"],
            ["worl", "d"],
        ],
    },
}

tokenizer = Tokenizer.from_json_str(json.dumps(config))
assert tokenizer.encode("hello world").ids == [11, 15], tokenizer.encode("hello world").ids
assert tokenizer.encode("<control>").ids == [21], tokenizer.encode("<control>").ids
assert tokenizer.encode_ordinary("<control>").ids == [16, 17, 4, 18, 19, 6, 4, 3, 20], \
    tokenizer.encode_ordinary("<control>").ids

print("PASS: tokenizer.json encode/ordinary")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: tokenizer.json test exited %s\n%s\n' "${rc}" "${output}" >&2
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
    if ! test_tiktoken_tokenization; then
        failures=$((failures + 1))
    fi
    if ! test_tokenizer_json; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
