#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON="python3"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local output rc

    if ! command -v sphinx-build >/dev/null 2>&1; then
        fail "binary not found: sphinx-build"
        return 1
    fi

    if output="$(sphinx-build --version 2>&1)"; then
        :
    else
        rc=$?
        fail "sphinx-build --version exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "sphinx-build ${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<sphinx-build ${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: exact version %s\n' "${output}"
}

test_build_docs() {
    local output rc

    if output="$(${PYTHON} -c 'import sphinx; print(sphinx.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        fail "import sphinx exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        fail "module version mismatch: expected=<${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    WORK_DIR="$(mktemp -d /tmp/sphinx-test.XXXXXX)" || {
        fail "cannot create temporary working directory"
        return 1
    }

    mkdir -p "${WORK_DIR}/source"
    printf 'project = "test"\n' > "${WORK_DIR}/source/conf.py"
    printf 'Test\n====\n\nHello Sphinx.\n' > "${WORK_DIR}/source/index.rst"

    if output="$(sphinx-build -M html "${WORK_DIR}/source" "${WORK_DIR}/build" 2>&1)"; then
        :
    else
        rc=$?
        fail "sphinx-build exited ${rc}: ${output}"
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/build/html/index.html" ]]; then
        fail "sphinx-build did not generate html/index.html"
        return 1
    fi

    if ! grep -q "Hello Sphinx" "${WORK_DIR}/build/html/index.html"; then
        fail "generated HTML does not contain document content"
        return 1
    fi

    printf 'PASS: HTML documentation build\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_build_docs; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
