#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_BIN="opencode"
WORK_DIR=""
PROJECT_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

run_opencode() {
    local directory="$1"
    shift
    (
        cd "${directory}" || exit 1
        exec env \
            HOME="${WORK_DIR}/home" \
            XDG_CONFIG_HOME="${WORK_DIR}/config" \
            XDG_DATA_HOME="${WORK_DIR}/data" \
            XDG_CACHE_HOME="${WORK_DIR}/cache" \
            XDG_STATE_HOME="${WORK_DIR}/state" \
            TMPDIR="${WORK_DIR}/tmp" \
            NO_COLOR=1 \
            TERM=dumb \
            "${APP_BIN}" "$@"
    )
}

test_version() {
    local out err rc

    out="$(run_opencode "${WORK_DIR}" --version 2>"${WORK_DIR}/version.stderr")"
    rc=$?
    err="$(<"${WORK_DIR}/version.stderr")"
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: %s --version exited %s: %s\n' "${APP_BIN}" "${rc}" "${err}" >&2
        return 1
    fi

    local actual_version="${out}"
    actual_version="${actual_version#${APP_BIN} }"
    actual_version="${actual_version#v}"
    if [[ "${actual_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> stderr=<%s>\n' \
            "${EXPECTED_VERSION}" "${out}" "${err}" >&2
        return 1
    fi

    printf 'PASS: %s --version reports exact version: %s\n' "${APP_BIN}" "${out}"
    return 0
}

test_debug_paths() {
    local out rc err key expected_dir missing line_count

    out="$(run_opencode "${WORK_DIR}" debug paths 2>"${WORK_DIR}/paths.stderr")"
    rc=$?
    err="$(<"${WORK_DIR}/paths.stderr")"
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: %s debug paths exited %s: %s\n' "${APP_BIN}" "${rc}" "${err}" >&2
        return 1
    fi

    missing=""
    for line in \
        "home ${WORK_DIR}/home" \
        "data ${WORK_DIR}/data/opencode" \
        "bin ${WORK_DIR}/cache/opencode/bin" \
        "log ${WORK_DIR}/data/opencode/log" \
        "repos ${WORK_DIR}/data/opencode/repos" \
        "cache ${WORK_DIR}/cache/opencode" \
        "config ${WORK_DIR}/config/opencode" \
        "state ${WORK_DIR}/state/opencode" \
        "tmp ${WORK_DIR}/tmp/opencode" \
        "db ${WORK_DIR}/data/opencode/opencode.db"; do
        key="${line%% *}"
        expected_dir="${line#* }"
        if ! printf '%s\n' "${out}" | awk -v k="${key}" -v v="${expected_dir}" '$1 == k && $2 == v { found = 1 } END { exit !found }'; then
            missing="${missing} ${key}"
        fi
    done

    line_count="$(printf '%s\n' "${out}" | awk 'NF > 0 { n++ } END { print n + 0 }')"
    if [[ -n "${missing}" || "${line_count}" -ne 10 ]]; then
        printf 'FAIL: debug paths unexpected output (missing:%s lines=%s):\n%s\n' \
            "${missing}" "${line_count}" "${out}" >&2
        return 1
    fi

    for expected_dir in \
        "${WORK_DIR}/data/opencode" \
        "${WORK_DIR}/cache/opencode/bin" \
        "${WORK_DIR}/data/opencode/log" \
        "${WORK_DIR}/data/opencode/repos" \
        "${WORK_DIR}/config/opencode" \
        "${WORK_DIR}/state/opencode" \
        "${WORK_DIR}/tmp/opencode"; do
        if [[ ! -d "${expected_dir}" ]]; then
            printf 'FAIL: debug paths did not initialize directory: %s\n' "${expected_dir}" >&2
            return 1
        fi
    done

    printf 'PASS: debug paths reports all XDG locations and initializes directories\n'
    return 0
}

test_debug_config() {
    local rc err config_file

    config_file="${WORK_DIR}/config.json"
    printf '{"model":"testprovider/testmodel","username":"fixture-user"}\n' \
        > "${PROJECT_DIR}/opencode.json"

    run_opencode "${PROJECT_DIR}" debug config \
        > "${config_file}" 2>"${WORK_DIR}/config.stderr"
    rc=$?
    err="$(<"${WORK_DIR}/config.stderr")"
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: %s debug config exited %s: %s\n' "${APP_BIN}" "${rc}" "${err}" >&2
        return 1
    fi

    if ! grep -Eq '"providerID"[[:space:]]*:[[:space:]]*"testprovider"' "${config_file}" \
        || ! grep -Eq '"model"[[:space:]]*:[[:space:]]*"testmodel"' "${config_file}" \
        || ! grep -Eq '"username"[[:space:]]*:[[:space:]]*"fixture-user"' "${config_file}"; then
        printf 'FAIL: debug config did not resolve project configuration:\n%s\n' \
            "$(<"${config_file}")" >&2
        return 1
    fi

    printf 'PASS: debug config resolves project configuration file\n'
    return 0
}

main() {
    WORK_DIR="$(mktemp -d)" || {
        printf 'FATAL: unable to create temporary directory\n' >&2
        return 1
    }
    mkdir -p \
        "${WORK_DIR}/home" \
        "${WORK_DIR}/config" \
        "${WORK_DIR}/data" \
        "${WORK_DIR}/cache" \
        "${WORK_DIR}/state" \
        "${WORK_DIR}/tmp"
    PROJECT_DIR="${WORK_DIR}/project"
    mkdir -p "${PROJECT_DIR}"

    local failures=0
    test_version || failures=$((failures + 1))
    test_debug_paths || failures=$((failures + 1))
    test_debug_config || failures=$((failures + 1))

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
