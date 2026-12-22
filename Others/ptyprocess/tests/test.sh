#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON="python3"

test_version() {
    local output

    if ! command -v "${PYTHON}" >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in image\n' >&2
        return 1
    fi

    if ! output="$("${PYTHON}" -c 'import ptyprocess; print(ptyprocess.__version__)' 2>&1)"; then
        printf 'FAIL: importing ptyprocess failed: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_pty_interaction() {
    local output

    if ! output="$("${PYTHON}" - <<'PY' 2>&1
import select
import sys
from ptyprocess import PtyProcessUnicode

child_code = (
    'import signal, sys; signal.alarm(10); '
    'print("PTY_READY", flush=True); '
    'line = sys.stdin.readline().strip(); '
    'print("GOT:" + line, flush=True); '
    'print("ISATTY:" + str(sys.stdout.isatty()), flush=True)'
)
p = PtyProcessUnicode.spawn([sys.executable, "-c", child_code])
lines = []

def read_until(needle, timeout=10.0):
    import time
    deadline = time.monotonic() + timeout
    while needle not in "\n".join(lines):
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise AssertionError("timed out waiting for %r; got %r" % (needle, lines))
        ready, _, _ = select.select([p.fd], [], [], remaining)
        if not ready:
            continue
        try:
            line = p.readline()
        except EOFError:
            break
        lines.append(line.strip())

try:
    read_until("PTY_READY")
    p.write("ping\n")
    read_until("GOT:ping")
    read_until("ISATTY:True")
    rc = p.wait()
    if rc != 0:
        raise AssertionError("expected child exit status 0, got %r" % (rc,))
    print("OK:" + "|".join(lines))
finally:
    p.close(force=True)
PY
)"; then
        printf 'FAIL: PTY interaction failed: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != OK:* ]]; then
        printf 'FAIL: unexpected PTY interaction output: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: PTY spawn/read/write/wait: %s\n' "${output}"
}

test_exit_status() {
    local output

    if ! output="$("${PYTHON}" - <<'PY' 2>&1
import sys
from ptyprocess import PtyProcess

p = PtyProcess.spawn([sys.executable, "-c", "import sys; sys.exit(7)"])
try:
    rc = p.wait()
finally:
    p.close(force=True)
if rc != 7:
    raise AssertionError("expected exit status 7, got %r" % (rc,))
print("EXITSTATUS:%d" % rc)
PY
)"; then
        printf 'FAIL: exit status propagation failed: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "EXITSTATUS:7" ]]; then
        printf 'FAIL: unexpected exit status output: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: child exit status propagation\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_pty_interaction; then
        failures=$((failures + 1))
    fi
    if ! test_exit_status; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
