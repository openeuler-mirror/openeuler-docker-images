#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON_BIN="python3"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

require_python() {
    if ! command -v "${PYTHON_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: python interpreter not found: %s\n' "${PYTHON_BIN}" >&2
        return 1
    fi
    return 0
}

test_version() {
    local output rc

    if ! require_python; then
        return 1
    fi

    if output="$("${PYTHON_BIN}" -c 'import numpy as np; print(np.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: numpy version import exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: numpy version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: numpy reports exact version: %s\n' "${output}"
}

test_array_arithmetic() {
    local output rc expected="[3, 5, 7]|15"

    if ! require_python; then
        return 1
    fi

    if output="$("${PYTHON_BIN}" -c 'import numpy as np
a = np.array([1, 2, 3], dtype=np.int64)
b = a * 2
b = b + np.array([1, 1, 1], dtype=np.int64)
print("{}|{}".format(b.tolist(), int(b.sum())))' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: array arithmetic command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: array arithmetic result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: numpy array arithmetic and broadcasting: %s\n' "${output}"
}

test_dot_product() {
    local output rc expected="34"

    if ! require_python; then
        return 1
    fi

    if output="$("${PYTHON_BIN}" -c 'import numpy as np
a = np.array([1, 2, 3], dtype=np.int64)
b = np.array([3, 5, 7], dtype=np.int64)
print(int(np.dot(a, b)))' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: dot product command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: dot product mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: numpy dot product: %s\n' "${output}"
}

test_linalg_solve() {
    local output rc expected="[3, 2]"

    if ! require_python; then
        return 1
    fi

    if output="$("${PYTHON_BIN}" -c 'import numpy as np
a = np.array([[2.0, 0.0], [0.0, 4.0]])
b = np.array([6.0, 8.0])
x = np.linalg.solve(a, b)
print([int(round(v)) for v in x])' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: linalg solve command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: linalg solve mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: numpy linear algebra solve: %s\n' "${output}"
}

test_fft_roundtrip() {
    local output rc expected="[1, 1, 1, 1]|[1, 0, 0, 0]"

    if ! require_python; then
        return 1
    fi

    if output="$("${PYTHON_BIN}" -c 'import numpy as np
signal = np.array([1.0, 0.0, 0.0, 0.0])
spectrum = np.fft.fft(signal)
restored = np.fft.ifft(spectrum)
print("{}|{}".format(
    [int(round(v)) for v in spectrum.real],
    [int(round(v)) for v in restored.real]))' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: fft roundtrip command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: fft roundtrip mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: numpy fft and ifft roundtrip: %s\n' "${output}"
}

test_save_load_npy() {
    local output rc expected="[[0, 1, 2], [3, 4, 5]]|int64|True"

    if ! require_python; then
        return 1
    fi

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }

    if output="$("${PYTHON_BIN}" -c 'import sys
import numpy as np
path = sys.argv[1]
original = np.arange(6, dtype=np.int64).reshape(2, 3)
np.save(path, original)
loaded = np.load(path)
print("{}|{}|{}".format(
    loaded.tolist(), loaded.dtype, np.array_equal(loaded, original)))' \
        "${WORK_DIR}/array.npy" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: npy save/load command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: npy save/load mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: numpy npy save and load roundtrip: %s\n' "${output}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_array_arithmetic; then
        failures=$((failures + 1))
    fi
    if ! test_dot_product; then
        failures=$((failures + 1))
    fi
    if ! test_linalg_solve; then
        failures=$((failures + 1))
    fi
    if ! test_fft_roundtrip; then
        failures=$((failures + 1))
    fi
    if ! test_save_load_npy; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
