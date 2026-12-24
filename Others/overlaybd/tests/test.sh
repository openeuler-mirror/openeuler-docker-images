#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BIN_DIR="/opt/overlaybd/bin"
TCMU_BIN="${BIN_DIR}/overlaybd-tcmu"
ZFILE_BIN="${BIN_DIR}/overlaybd-zfile"
CREATE_BIN="${BIN_DIR}/overlaybd-create"
COMMIT_BIN="${BIN_DIR}/overlaybd-commit"

WORK_DIR=""
SERVER_PID=""

cleanup() {
    if [[ -n "${SERVER_PID}" ]]; then
        kill "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

output_has_line() {
    local output="$1"
    local expected="$2"
    grep -Fxq -- "${expected}" <<< "${output}"
}

test_version() {
    local log_file="/var/log/overlaybd.log"
    local expected="overlaybd/${EXPECTED_VERSION}"
    local found=""
    local found_version=""
    local i

    if [[ ! -x "${TCMU_BIN}" ]]; then
        printf 'FAIL: overlaybd-tcmu binary not found: %s\n' "${TCMU_BIN}" >&2
        return 1
    fi

    rm -f "${log_file}"

    "${TCMU_BIN}" >/dev/null 2>&1 &
    SERVER_PID=$!

    for ((i = 0; i < 100; i++)); do
        if [[ -f "${log_file}" ]] && grep -q 'current version:' "${log_file}"; then
                found="$(sed -n 's/.*current version: *//p' "${log_file}" | tail -n 1 | tr -d '`' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
            break
        fi
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            if [[ -f "${log_file}" ]] && grep -q 'current version:' "${log_file}"; then
                found="$(sed -n 's/.*current version: *//p' "${log_file}" | tail -n 1 | tr -d '`' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
            fi
            break
        fi
        sleep 0.1
    done

    if kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill "${SERVER_PID}" 2>/dev/null
    fi
    wait "${SERVER_PID}" 2>/dev/null
    SERVER_PID=""

    if [[ -z "${found}" ]]; then
        printf 'FAIL: overlaybd-tcmu did not report its version in %s\n' "${log_file}" >&2
        if [[ -f "${log_file}" ]]; then
            printf 'log tail:\n' >&2
            tail -n 20 "${log_file}" >&2
        else
            printf 'log file was not created\n' >&2
        fi
        return 1
    fi

    found_version="${found#overlaybd/}"
    if [[ "${found_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${found_version}" >&2
        return 1
    fi

    if [[ "${found}" != "overlaybd/${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version prefix mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${found}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${found}"
}

test_lsmt_create_commit() {
    local dir="${WORK_DIR}/lsmt"
    local data="${dir}/data"
    local index="${dir}/index"
    local commit="${dir}/commit"
    local err_file="${dir}/cmd.err"
    local output rc expected

    mkdir -p "${dir}"

    if output="$("${CREATE_BIN}" "${data}" "${index}" 1 2>"${err_file}")"; then
        :
    else
        rc=$?
        printf 'FAIL: overlaybd-create exited %s: %s\n' \
            "${rc}" "$(cat "${err_file}")" >&2
        return 1
    fi

    expected="overlaybd-create has created files SUCCESSFULLY"
    if ! output_has_line "${output}" "${expected}"; then
        printf 'FAIL: overlaybd-create output missing expected line: <%s>\n' \
            "${expected}" >&2
        return 1
    fi

    if [[ ! -s "${data}" || ! -s "${index}" ]]; then
        printf 'FAIL: overlaybd-create did not produce non-empty data/index files\n' >&2
        return 1
    fi

    if output="$("${COMMIT_BIN}" "${data}" "${index}" "${commit}" 2>"${err_file}")"; then
        :
    else
        rc=$?
        printf 'FAIL: overlaybd-commit exited %s: %s\n' \
            "${rc}" "$(cat "${err_file}")" >&2
        return 1
    fi

    expected="overlaybd-commit has committed files SUCCESSFULLY"
    if ! output_has_line "${output}" "${expected}"; then
        printf 'FAIL: overlaybd-commit output missing expected line: <%s>\n' \
            "${expected}" >&2
        return 1
    fi

    if [[ ! -s "${commit}" ]]; then
        printf 'FAIL: overlaybd-commit did not produce a non-empty commit file\n' >&2
        return 1
    fi

    printf 'PASS: overlaybd-create and overlaybd-commit produced a committed layer\n'
}

test_zfile_roundtrip() {
    local dir="${WORK_DIR}/zfile"
    local src="${dir}/payload.bin"
    local zfile="${dir}/payload.zfile"
    local restored="${dir}/restored.bin"
    local err_file="${dir}/cmd.err"
    local output rc expected orig_sha restored_sha i

    mkdir -p "${dir}"

    : > "${src}"
    for ((i = 1; i <= 4096; i++)); do
        printf 'overlaybd-zfile-payload-line-%05d\n' "${i}"
    done > "${src}"

    read -r orig_sha _ < <(sha256sum "${src}")

    if output="$("${ZFILE_BIN}" --algorithm lz4 "${src}" "${zfile}" 2>"${err_file}")"; then
        :
    else
        rc=$?
        printf 'FAIL: overlaybd-zfile compress exited %s: %s\n' \
            "${rc}" "$(cat "${err_file}")" >&2
        return 1
    fi

    if ! output_has_line "${output}" "compress file ${src} as ${zfile}" || \
        ! output_has_line "${output}" "compress file done."; then
        printf 'FAIL: overlaybd-zfile compress output missing expected lines\n' >&2
        return 1
    fi

    if output="$("${ZFILE_BIN}" --verify "${zfile}" 2>"${err_file}")"; then
        :
    else
        rc=$?
        printf 'FAIL: overlaybd-zfile --verify exited %s: %s\n' \
            "${rc}" "$(cat "${err_file}")" >&2
        return 1
    fi

    expected="${zfile} is a valid zfile blob."
    if ! output_has_line "${output}" "${expected}"; then
        printf 'FAIL: overlaybd-zfile --verify output missing expected line: <%s>\n' \
            "${expected}" >&2
        return 1
    fi

    if output="$("${ZFILE_BIN}" -x "${zfile}" "${restored}" 2>"${err_file}")"; then
        :
    else
        rc=$?
        printf 'FAIL: overlaybd-zfile extract exited %s: %s\n' \
            "${rc}" "$(cat "${err_file}")" >&2
        return 1
    fi

    if ! output_has_line "${output}" "decompress file ${zfile} as ${restored}" || \
        ! output_has_line "${output}" "decompress file done."; then
        printf 'FAIL: overlaybd-zfile extract output missing expected lines\n' >&2
        return 1
    fi

    read -r restored_sha _ < <(sha256sum "${restored}")
    if [[ "${restored_sha}" != "${orig_sha}" ]]; then
        printf 'FAIL: extracted content mismatch: expected sha256=<%s> actual=<%s>\n' \
            "${orig_sha}" "${restored_sha}" >&2
        return 1
    fi

    printf 'PASS: zfile compress, verify and extract roundtrip matched original data\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_lsmt_create_commit; then
        failures=$((failures + 1))
    fi
    if ! test_zfile_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
