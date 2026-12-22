#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_version() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in runtime image\n' >&2
        return 1
    fi

    if output="$(python3 -c 'import deepagents; print(deepagents.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: deepagents version import exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_core_function() {
    local output rc

    if output="$(python3 - "${EXPECTED_VERSION}" <<'PY' 2>&1
import os
import sys
import tempfile

import deepagents
from deepagents.backends.filesystem import FilesystemBackend

expected = sys.argv[1]
if deepagents.__version__ != expected:
    raise AssertionError(
        f"version mismatch inside functional test: {deepagents.__version__!r} != {expected!r}"
    )

with tempfile.TemporaryDirectory(prefix="deepagents-test-") as root:
    backend = FilesystemBackend(root_dir=root, virtual_mode=True)

    write_result = backend.write("/notes/hello.txt", "alpha\nbeta\n")
    assert write_result.error is None, f"write failed: {write_result}"
    assert write_result.path == "/notes/hello.txt", f"write path mismatch: {write_result}"

    read_result = backend.read("/notes/hello.txt")
    assert read_result.error is None, f"read failed: {read_result}"
    assert read_result.file_data is not None, f"missing file_data: {read_result}"
    assert read_result.file_data["content"] == "alpha\nbeta\n", (
        f"read content mismatch: {read_result.file_data['content']!r}"
    )

    edit_result = backend.edit("/notes/hello.txt", "beta", "gamma")
    assert edit_result.error is None, f"edit failed: {edit_result}"
    assert edit_result.occurrences == 1, f"edit occurrences mismatch: {edit_result}"

    read_edited = backend.read("/notes/hello.txt")
    assert read_edited.error is None, f"read after edit failed: {read_edited}"
    assert read_edited.file_data is not None, f"missing file_data after edit: {read_edited}"
    assert read_edited.file_data["content"] == "alpha\ngamma\n", (
        f"edited content mismatch: {read_edited.file_data['content']!r}"
    )

    on_disk = os.path.join(root, "notes", "hello.txt")
    with open(on_disk, encoding="utf-8") as handle:
        disk_content = handle.read()
    assert disk_content == "alpha\ngamma\n", f"on-disk content mismatch: {disk_content!r}"

    ls_result = backend.ls("/notes")
    assert ls_result.error is None, f"ls failed: {ls_result}"
    assert ls_result.entries is not None, f"missing ls entries: {ls_result}"
    assert any(
        entry.get("path", "").endswith("notes/hello.txt") for entry in ls_result.entries
    ), f"written file missing from ls: {ls_result.entries}"

    grep_result = backend.grep("gamma", path="/notes")
    assert grep_result.error is None, f"grep failed: {grep_result}"
    assert grep_result.matches, f"grep returned no matches: {grep_result}"
    assert any(
        match.get("text") == "gamma"
        and match.get("path", "").endswith("notes/hello.txt")
        for match in grep_result.matches
    ), f"grep match mismatch: {grep_result.matches}"

    glob_result = backend.glob("*.txt", path="/notes")
    assert glob_result.error is None, f"glob failed: {glob_result}"
    assert glob_result.matches, f"glob returned no matches: {glob_result}"
    assert any(
        match.get("path", "").endswith("notes/hello.txt") for match in glob_result.matches
    ), f"glob match mismatch: {glob_result.matches}"

    delete_result = backend.delete("/notes/hello.txt")
    assert delete_result.error is None, f"delete failed: {delete_result}"
    assert delete_result.path == "/notes/hello.txt", f"delete path mismatch: {delete_result}"
    assert not os.path.exists(on_disk), "file still exists on disk after delete"

    read_deleted = backend.read("/notes/hello.txt")
    assert read_deleted.error is not None, f"read after delete unexpectedly succeeded: {read_deleted}"

print("OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: deepagents filesystem backend test exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "OK" ]]; then
        printf 'FAIL: unexpected functional output: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: filesystem backend write/read/edit/ls/grep/glob/delete\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
