#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

D3D_HOME="${D3D_HOME:-/opt/delft3d}"
BINARY="${D3D_HOME}/bin/dflowfm"
RUN_DIMR="${D3D_HOME}/bin/run_dimr.sh"
EXAMPLE_SRC="${D3D_HOME}/examples/01_dflowfm_sequential"
WORK_DIR=""
SIM_PID=""

cleanup() {
    if [[ -n "${SIM_PID}" ]]; then
        kill -TERM -- "-${SIM_PID}" 2>/dev/null
        sleep 1
        kill -KILL -- "-${SIM_PID}" 2>/dev/null
        wait "${SIM_PID}" 2>/dev/null
        SIM_PID=""
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_dflowfm_version_output() {
    local output rc first_line actual_release version_file

    if [[ ! -x "${BINARY}" ]]; then
        printf 'FAIL: dflowfm executable not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    version_file="${D3D_HOME}/VERSION"
    if [[ ! -r "${version_file}" ]]; then
        printf 'FAIL: release metadata file not readable: %s\n' "${version_file}" >&2
        return 1
    fi
    actual_release="$(<"${version_file}")"
    if [[ "${actual_release}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: release version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual_release}" >&2
        return 1
    fi

    if output="$(cd "${WORK_DIR}" && "${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: dflowfm --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ ! "${first_line}" =~ ^Deltares,\ D-Flow\ FM\ Version\ [0-9]+\.[0-9]+\.[0-9]+\.[^,]+,\ .+$ ]]; then
        printf 'FAIL: version output missing exact D-Flow FM version header: %s\n' "${first_line}" >&2
        return 1
    fi

    if [[ "${output}" != *"Compiled with support for:"* ]]; then
        printf 'FAIL: version output missing build feature report: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: release %s and dflowfm --version header/features verified\n' "${actual_release}"
}

check_netcdf_file() {
    local file="$1" magic=""

    if [[ ! -s "${file}" ]]; then
        printf 'FAIL: expected non-empty NetCDF output missing: %s\n' "${file}" >&2
        return 1
    fi

    magic="$(head -c 3 "${file}" 2>/dev/null)"
    if [[ "${magic}" != "CDF" ]]; then
        printf 'FAIL: file is not classic NetCDF (CDF header): %s\n' "${file}" >&2
        return 1
    fi

    return 0
}

test_dflowfm_example_simulation() {
    local example_dir="${WORK_DIR}/example"
    local log_file="${WORK_DIR}/run_dimr.log"
    local dia_file
    local rc elapsed=0 max_wait=600

    if [[ ! -d "${EXAMPLE_SRC}" ]]; then
        printf 'FAIL: bundled example directory not found: %s\n' "${EXAMPLE_SRC}" >&2
        return 1
    fi
    if [[ ! -x "${RUN_DIMR}" ]]; then
        printf 'FAIL: run_dimr.sh not executable: %s\n' "${RUN_DIMR}" >&2
        return 1
    fi

    if ! cp -r "${EXAMPLE_SRC}" "${example_dir}"; then
        printf 'FAIL: could not copy example model to writable work directory\n' >&2
        return 1
    fi

    set -m
    (
        cd "${example_dir}" && "${RUN_DIMR}" -m dimr_config.xml
    ) > "${log_file}" 2>&1 &
    SIM_PID=$!
    set +m

    while kill -0 "${SIM_PID}" 2>/dev/null; do
        if (( elapsed >= max_wait )); then
            kill -TERM -- "-${SIM_PID}" 2>/dev/null
            sleep 1
            kill -KILL -- "-${SIM_PID}" 2>/dev/null
            wait "${SIM_PID}" 2>/dev/null
            SIM_PID=""
            printf 'FAIL: D-Flow FM example simulation timed out after %s seconds\n' "${max_wait}" >&2
            if [[ -f "${log_file}" ]]; then
                tail -n 40 "${log_file}" >&2
            fi
            return 1
        fi
        sleep 1
        elapsed=$((elapsed + 1))
    done

    wait "${SIM_PID}"
    rc=$?
    SIM_PID=""
    if (( rc != 0 )); then
        printf 'FAIL: run_dimr.sh exited %s\n' "${rc}" >&2
        if [[ -f "${log_file}" ]]; then
            tail -n 40 "${log_file}" >&2
        fi
        return 1
    fi

    dia_file="${example_dir}/dflowfm/output/f34.dia"
    if [[ ! -f "${dia_file}" ]]; then
        printf 'FAIL: D-Flow FM diagnostics file not produced: %s\n' "${dia_file}" >&2
        return 1
    fi
    if ! grep -Fq "Computation finished at:" "${dia_file}"; then
        printf 'FAIL: simulation did not reach completion marker in %s\n' "${dia_file}" >&2
        return 1
    fi

    if ! check_netcdf_file "${example_dir}/dflowfm/output/f34_his.nc"; then
        return 1
    fi
    if ! check_netcdf_file "${example_dir}/dflowfm/output/f34_map.nc"; then
        return 1
    fi

    printf 'PASS: D-Flow FM example simulation completed and wrote NetCDF history/map output\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"

    if ! test_dflowfm_version_output; then
        failures=$((failures + 1))
    fi
    if ! test_dflowfm_example_simulation; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
