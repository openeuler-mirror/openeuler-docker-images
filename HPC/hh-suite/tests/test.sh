#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# HH-suite binaries are installed under /usr/local/hh-suite/bin (see Dockerfile
# ENV PATH).  The version is the real release number compiled into every tool
# (CMake HHSUITE_VERSION_MAJOR/MINOR/PATCH) and printed by each tool's `-h`
# help banner, e.g. `hhsearch -h` emits "HHsearch 3.3.0" as its first line.

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local first
    if ! command -v hhsearch >/dev/null 2>&1; then
        echo "FAIL: hhsearch not found on PATH"
        return 1
    fi
    first="$(hhsearch -h 2>/dev/null | head -n 1)"
    if [ "${first}" = "HHsearch ${EXPECTED_VERSION}" ]; then
        echo "PASS: exact version ${first}"
        return 0
    fi
    echo "FAIL: expected 'HHsearch ${EXPECTED_VERSION}', got '${first}'"
    return 1
}

test_binaries() {
    local missing="" bin
    for bin in hhblits hhsearch hhalign hhmake hhfilter hhconsensus; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            missing="${missing} ${bin}"
        fi
    done
    if [ -n "${missing}" ]; then
        echo "FAIL: missing HH-suite binaries:${missing}"
        return 1
    fi
    echo "PASS: core HH-suite binaries available"
    return 0
}

test_hhmake() {
    local rc hhm
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/hhsuite-test.XXXXXX")"

    cat > "${WORKDIR}/aln.a2m" <<'EOF'
>seq1
ACDEFGHIKLMNPQ
>seq2
ACDDEGHIQLMNPK
EOF

    hhm="${WORKDIR}/out.hhm"
    hhmake -v 0 -i "${WORKDIR}/aln.a2m" -o "${hhm}" >/dev/null 2>&1
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: hhmake exited ${rc}"
        return 1
    fi
    if [ ! -s "${hhm}" ]; then
        echo "FAIL: hhmake did not produce a non-empty HHM file"
        return 1
    fi
    if ! grep -q '^NAME  seq1' "${hhm}"; then
        echo "FAIL: HHM output missing query name record"
        return 1
    fi
    if ! grep -q '^LENG  14 match states' "${hhm}"; then
        echo "FAIL: HHM output missing expected 14 match states"
        return 1
    fi
    if ! grep -q '^HMM ' "${hhm}"; then
        echo "FAIL: HHM output missing HMM emission probability table"
        return 1
    fi

    echo "PASS: hhmake built a valid 14-state HMM profile from the alignment"
    return 0
}

main() {
    local failures=0

    test_version   || failures=$((failures + 1))
    test_binaries  || failures=$((failures + 1))
    test_hhmake    || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
