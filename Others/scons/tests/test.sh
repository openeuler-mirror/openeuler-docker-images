#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
SCONS_BIN="scons"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc version_line token base pkg_version

    if ! command -v "${SCONS_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${SCONS_BIN}" >&2
        return 1
    fi

    if output="$("${SCONS_BIN}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: scons --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! version_line="$(printf '%s\n' "${output}" | grep -m1 -E '^[[:space:]]*SCons: v')"; then
        printf 'FAIL: no SCons version line in output: %s\n' "${output}" >&2
        return 1
    fi

    token="${version_line#*SCons: v}"
    token="${token%%,*}"
    base="${token}"
    if [[ "${token}" =~ ^(.+)\.[0-9a-f]{7,}$ ]]; then
        base="${BASH_REMATCH[1]}"
    fi

    if [[ "${base}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch from scons --version: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${base}" >&2
        return 1
    fi

    if ! pkg_version="$(python3 -c 'import SCons; print(SCons.__version__)' 2>&1)"; then
        printf 'FAIL: python3 could not read SCons.__version__: %s\n' "${pkg_version}" >&2
        return 1
    fi

    if [[ "${pkg_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: package version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${pkg_version}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${pkg_version}"
}

test_core_function() {
    local output rc actual

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temp dir\n' >&2
        return 1
    }

    if ! printf 'first-content\n' > "${WORK_DIR}/input.txt"; then
        printf 'FAIL: could not write input file\n' >&2
        return 1
    fi

    if ! cat > "${WORK_DIR}/SConstruct" <<'SCONSTRUCT'
env = Environment()
env.Command('output.txt', 'input.txt', 'cp $SOURCE $TARGET')
SCONSTRUCT
    then
        printf 'FAIL: could not write SConstruct\n' >&2
        return 1
    fi

    if output="$("${SCONS_BIN}" -C "${WORK_DIR}" -Q 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: scons build exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -f "${WORK_DIR}/output.txt" ]]; then
        printf 'FAIL: scons did not produce output.txt\n' >&2
        return 1
    fi

    actual="$(<"${WORK_DIR}/output.txt")"
    if [[ "${actual}" != "first-content" ]]; then
        printf 'FAIL: build output mismatch: expected=<first-content> actual=<%s>\n' \
            "${actual}" >&2
        return 1
    fi

    if ! printf 'second-content\n' > "${WORK_DIR}/input.txt"; then
        printf 'FAIL: could not update input file\n' >&2
        return 1
    fi

    if output="$("${SCONS_BIN}" -C "${WORK_DIR}" -Q 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: incremental scons build exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    actual="$(<"${WORK_DIR}/output.txt")"
    if [[ "${actual}" != "second-content" ]]; then
        printf 'FAIL: incremental rebuild mismatch: expected=<second-content> actual=<%s>\n' \
            "${actual}" >&2
        return 1
    fi

    if output="$("${SCONS_BIN}" -C "${WORK_DIR}" -Q -c 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: scons clean exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ -e "${WORK_DIR}/output.txt" ]]; then
        printf 'FAIL: scons -c did not remove output.txt\n' >&2
        return 1
    fi

    printf 'PASS: SCons build, incremental rebuild and clean work\n'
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
