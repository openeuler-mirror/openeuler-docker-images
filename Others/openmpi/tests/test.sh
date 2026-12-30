#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

OMPI_INFO="ompi_info"
MPICC="mpicc"
MPIRUN="mpirun"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first_line actual_version

    if ! command -v "${OMPI_INFO}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${OMPI_INFO}" >&2
        return 1
    fi

    output="$("${OMPI_INFO}" --version 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: ompi_info --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    actual_version="${first_line#Open MPI v}"
    if [[ "${first_line}" != "Open MPI v${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version line mismatch: expected=<Open MPI v%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${first_line}" >&2
        return 1
    fi
    if [[ "${actual_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual_version}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${first_line}"
}

test_mpicc_compile() {
    local output rc

    if ! command -v "${MPICC}" >/dev/null 2>&1; then
        printf 'FAIL: wrapper compiler not found: %s\n' "${MPICC}" >&2
        return 1
    fi

    cat > "${WORK_DIR}/hello.c" <<'EOF'
#include <mpi.h>
#include <stdio.h>

int main(int argc, char **argv) {
    int rank = -1;
    int size = -1;

    MPI_Init(&argc, &argv);
    MPI_Comm_rank(MPI_COMM_WORLD, &rank);
    MPI_Comm_size(MPI_COMM_WORLD, &size);
    printf("HELLO rank=%d size=%d\n", rank, size);
    MPI_Finalize();
    return 0;
}
EOF

    output="$("${MPICC}" -o "${WORK_DIR}/hello" "${WORK_DIR}/hello.c" 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: mpicc compilation exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -x "${WORK_DIR}/hello" ]]; then
        printf 'FAIL: mpicc did not produce executable: %s\n' \
            "${WORK_DIR}/hello" >&2
        return 1
    fi

    printf 'PASS: mpicc compiled and linked an MPI C program\n'
}

test_mpirun_two_ranks() {
    local output rc

    if [[ ! -x "${WORK_DIR}/hello" ]]; then
        printf 'FAIL: compiled MPI program is missing, cannot run mpirun\n' >&2
        return 1
    fi

    output="$("${MPIRUN}" --allow-run-as-root --oversubscribe -np 2 \
        "${WORK_DIR}/hello" 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: mpirun exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! printf '%s\n' "${output}" | grep -qxF 'HELLO rank=0 size=2'; then
        printf 'FAIL: missing rank 0 output from 2-rank run: %s\n' \
            "${output}" >&2
        return 1
    fi

    if ! printf '%s\n' "${output}" | grep -qxF 'HELLO rank=1 size=2'; then
        printf 'FAIL: missing rank 1 output from 2-rank run: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: mpirun executed MPI program across 2 ranks\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_mpicc_compile; then
        failures=$((failures + 1))
    fi
    if ! test_mpirun_two_ranks; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
