#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON="python3"
GIGATOKEN_BIN="gigatoken"
# The image tag is the upstream commit hash. At the pinned commit the Cargo
# manifest declares this package version, which maturin installs as the Python
# distribution version. Semantic-version image tags are compared directly.
PINNED_UPSTREAM_VERSION="0.10.0"
WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

require_runtime() {
    local missing=0

    if ! command -v "${PYTHON}" >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in PATH\n' >&2
        missing=1
    fi
    if ! command -v "${GIGATOKEN_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: gigatoken CLI not found in PATH\n' >&2
        missing=1
    fi
    if (( missing > 0 )); then
        return 1
    fi

    printf 'PASS: python3 and gigatoken CLI are available\n'
}

prepare_fixtures() {
    if ! WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/gigatoken-test.XXXXXX")"; then
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    fi

    if ! "${PYTHON}" - "${WORKDIR}" <<'PY'
import json
import sys
from pathlib import Path

out = Path(sys.argv[1])

allowed = set(range(33, 127)) | set(range(161, 173)) | set(range(174, 256))
byte_to_unicode = {}
next_code = 256
for byte in range(256):
    if byte in allowed:
        byte_to_unicode[byte] = chr(byte)
    else:
        byte_to_unicode[byte] = chr(next_code)
        next_code += 1


def encode_token(text: str) -> str:
    return "".join(byte_to_unicode[b] for b in text.encode("utf-8"))


vocab = {byte_to_unicode[byte]: byte for byte in range(256)}
for token, token_id in (("He", 256), ("Hel", 257), ("Hell", 258), ("Hello", 259)):
    vocab[encode_token(token)] = token_id

spec = {
    "version": "1.0",
    "truncation": None,
    "padding": None,
    "added_tokens": [],
    "normalizer": None,
    "pre_tokenizer": {
        "type": "ByteLevel",
        "add_prefix_space": False,
        "trim_offsets": True,
        "use_regex": True,
    },
    "post_processor": None,
    "decoder": {
        "type": "ByteLevel",
        "add_prefix_space": False,
        "trim_offsets": True,
        "use_regex": True,
    },
    "model": {
        "type": "BPE",
        "dropout": None,
        "unk_token": None,
        "continuing_subword_prefix": None,
        "end_of_word_suffix": None,
        "fuse_unk": False,
        "byte_fallback": False,
        "vocab": vocab,
        "merges": ["H e", "He l", "Hel l", "Hell o"],
    },
}
(out / "tokenizer.json").write_text(
    json.dumps(spec, ensure_ascii=False), encoding="utf-8"
)
(out / "input.txt").write_text("Hello, world! " * 80000, encoding="utf-8")
PY
    then
        printf 'FAIL: could not generate offline tokenizer fixture\n' >&2
        return 1
    fi

    printf 'PASS: prepared offline tokenizer fixture\n'
}

test_version() {
    local output rc expected_package_version

    if [[ "${EXPECTED_VERSION}" =~ ^[0-9a-fA-F]{7,40}$ ]]; then
        expected_package_version="${PINNED_UPSTREAM_VERSION}"
    else
        expected_package_version="${EXPECTED_VERSION}"
    fi

    if output="$("${PYTHON}" - <<'PY'
import importlib.metadata

print(importlib.metadata.version("gigatoken"))
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: gigatoken metadata version lookup exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected_package_version}" ]]; then
        printf 'FAIL: gigatoken version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_package_version}" "${output}" >&2
        return 1
    fi

    if [[ "${EXPECTED_VERSION}" =~ ^[0-9a-fA-F]{7,40}$ ]]; then
        printf 'PASS: exact installed package version %s for commit-tagged image %s\n' \
            "${output}" "${EXPECTED_VERSION}"
    else
        printf 'PASS: exact installed package version %s\n' "${output}"
    fi
}

test_pretokenizer() {
    local output rc

    if output="$("${PYTHON}" - <<'PY'
import gigATOKEN
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: ...'
        return 1
    fi
}
