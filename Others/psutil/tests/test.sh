#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_version() {
    local output rc

    if output="$(python3 -c "import psutil; print(psutil.__version__)" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: import psutil exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version %s\n' "${output}"
}

test_core_function() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
import os

import psutil

assert psutil.cpu_count() and psutil.cpu_count() > 0, "cpu_count failed"
assert psutil.virtual_memory().total > 0, "virtual_memory failed"
assert psutil.disk_usage("/").total > 0, "disk_usage failed"
proc = psutil.Process(os.getpid())
assert proc.pid == os.getpid(), "process pid mismatch"
assert proc.name(), "process name missing"
assert proc.memory_info().rss > 0, "process memory_info failed"
assert any(p.pid == os.getpid() for p in psutil.process_iter(["pid"])), "process_iter missing current process"
print("PSUTIL_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: psutil probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "PSUTIL_OK" ]]; then
        printf 'FAIL: unexpected psutil probe result: <%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: psutil process and system probes\n'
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
