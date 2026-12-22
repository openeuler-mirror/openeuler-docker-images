#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 is not available in the runtime image\n' >&2
        return 1
    fi

    if output="$(python3 - <<'PY'
import deepagents
from importlib.metadata import version

metadata_version = version("deepagents")
if deepagents.__version__ != metadata_version:
    raise SystemExit(
        f"deepagents.__version__ {deepagents.__version__!r} "
        f"does not match distribution metadata {metadata_version!r}"
    )
print(metadata_version)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: version probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact deepagents version %s\n' "${output}"
}

test_filesystem_backend() {
    local output rc expected="filesystem backend write/read/edit/ls/glob/grep ok"

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary workspace\n' >&2
        return 1
    }

    if output="$(python3 - "${WORK_DIR}" <<'PY'
import sys

from deepagents import create_deep_agent
from deepagents.backends import FilesystemBackend

root_dir = sys.argv[1]
if not callable(create_deep_agent):
    raise AssertionError("create_deep_agent must be callable")

backend = FilesystemBackend(root_dir=root_dir, virtual_mode=True)

written = backend.write("/notes/hello.txt", "alpha\nbeta\n")
if written.error is not None or written.path != "/notes/hello.txt":
    raise AssertionError(f"write failed: {written!r}")

first_read = backend.read("/notes/hello.txt")
if first_read.error is not None or first_read.file_data is None:
    raise AssertionError(f"read failed: {first_read!r}")
if first_read.file_data["content"] != "alpha\nbeta\n":
    raise AssertionError(f"read content mismatch: {first_read.file_data!r}")

edited = backend.edit("/notes/hello.txt", "beta", "gamma")
if edited.error is not None or edited.occurrences != 1:
    raise AssertionError(f"edit failed: {edited!r}")

second_read = backend.read("/notes/hello.txt")
if second_read.error is not None or second_read.file_data is None:
    raise AssertionError(f"read after edit failed: {second_read!r}")
if second_read.file_data["content"] != "alpha\ngamma\n":
    raise AssertionError(f"edited content mismatch: {second_read.file_data!r}")

listed = backend.ls("/notes")
if listed.error is not None or listed.entries is None:
    raise AssertionError(f"ls failed: {listed!r}")
entry_paths = [entry["path"] for entry in listed.entries]
if "/notes/hello.txt" not in entry_paths:
    raise AssertionError(f"ls missing written file: {entry_paths!r}")

globbed = backend.glob("*.txt", path="/notes")
if globbed.error is not None or globbed.matches is None:
    raise AssertionError(f"glob failed: {globbed!r}")
glob_paths = [match["path"] for match in globbed.matches]
if glob_paths != ["/notes/hello.txt"]:
    raise AssertionError(f"glob result mismatch: {glob_paths!r}")

grepped = backend.grep("gamma", path="/notes")
if grepped.error is not None or grepped.matches is None:
    raise AssertionError(f"grep failed: {grepped!r}")
if len(grepped.matches) != 1:
    raise AssertionError(f"grep match count mismatch: {grepped.matches!r}")
match = grepped.matches[0]
if match["line"] != 2 or match["text"] != "gamma":
    raise AssertionError(f"grep match mismatch: {match!r}")

print("filesystem backend write/read/edit/ls/glob/grep ok")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: filesystem backend probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: core result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: filesystem backend write/read/edit/ls/glob/grep\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_filesystem_backend; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
