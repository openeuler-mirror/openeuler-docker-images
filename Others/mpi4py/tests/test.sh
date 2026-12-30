#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

export PATH="/usr/lib64/openmpi/bin:/usr/lib/openmpi/bin:${PATH}"
export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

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
        printf 'FAIL: python3 not found in PATH\n' >&2
        return 1
    fi

    if output="$(python3 -c "import mpi4py; print(mpi4py.__version__)" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: mpi4py version command exited %s: %s\n' \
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

test_mpi_point_to_point() {
    local script="${WORK_DIR}/p2p.py"
    local result="${WORK_DIR}/rank1.txt"
    local rank0="${result}.rank0"
    local out="${WORK_DIR}/mpiexec.out"
    local err="${WORK_DIR}/mpiexec.err"
    local mpiexec pid i rc actual expected

    if ! command -v mpiexec >/dev/null 2>&1; then
        printf 'FAIL: mpiexec not found in PATH\n' >&2
        return 1
    fi
    mpiexec="$(command -v mpiexec)"

    cat > "${script}" <<'PY'
import json
import sys

from mpi4py import MPI

comm = MPI.COMM_WORLD
rank = comm.Get_rank()
size = comm.Get_size()
result = sys.argv[1]

if size != 2:
    raise SystemExit(f"unexpected communicator size: {size}")

if rank == 0:
    payload = {"label": "mpi4py-core", "values": [1, 2, 3]}
    comm.send(payload, dest=1, tag=11)
    with open(result + ".rank0", "w", encoding="utf-8") as fh:
        fh.write("rank=0 size=%d\n" % size)
elif rank == 1:
    data = comm.recv(source=0, tag=11)
    with open(result, "w", encoding="utf-8") as fh:
        fh.write("rank=1 size=%d data=%s\n"
                 % (size, json.dumps(data, sort_keys=True)))
comm.Barrier()
PY

    "${mpiexec}" --allow-run-as-root -n 2 python3 "${script}" "${result}" \
        >"${out}" 2>"${err}" &
    pid=$!

    i=0
    while kill -0 "${pid}" 2>/dev/null; do
        i=$((i + 1))
        if (( i >= 60 )); then
            kill "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null
            printf 'FAIL: mpiexec did not finish within 60s\n' >&2
            printf 'stdout: %s\n' "$(<"${out}")" >&2
            printf 'stderr: %s\n' "$(<"${err}")" >&2
            return 1
        fi
        sleep 1
    done

    wait "${pid}"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: mpiexec exited %s\n' "${rc}" >&2
        printf 'stdout: %s\n' "$(<"${out}")" >&2
        printf 'stderr: %s\n' "$(<"${err}")" >&2
        return 1
    fi

    if [[ ! -f "${rank0}" || ! -f "${result}" ]]; then
        printf 'FAIL: rank output files missing (rank0=%s rank1=%s)\n' \
            "${rank0}" "${result}" >&2
        return 1
    fi

    actual="$(<"${rank0}")"
    expected="rank=0 size=2"
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: rank0 result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    actual="$(<"${result}")"
    expected='rank=1 size=2 data={"label": "mpi4py-core", "values": [1, 2, 3]}'
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: rank1 result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: 2-rank MPI point-to-point send/recv delivered expected payload\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary work directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_mpi_point_to_point; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
