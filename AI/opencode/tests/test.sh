#!/bin/bash
# KunpengTest functional test for opencode.
#
# CI runs this script inside the image under test via --entrypoint bash, with
# this directory mounted read-only at /tmp/eptest. opencode is a prebuilt CLI
# binary installed at /usr/local/bin/opencode; no background service is started.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="opencode"
APP_BIN="/usr/local/bin/opencode"
if [ ! -x "${APP_BIN}" ]; then
    APP_BIN="$(command -v opencode 2>/dev/null || true)"
fi
WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

run_clean() {
    local home="$1"
    shift
    exec env -i HOME="${home}" \
        PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
        "${APP_BIN}" "$@"
}

run_bounded() {
    local limit="$1"
    shift
    local outfile="${WORKDIR}/cmd.out"
    local pid waited rc
    rm -f "${outfile}"
    "$@" >"${outfile}" 2>&1 &
    pid=$!
    waited=0
    while kill -0 "${pid}" 2>/dev/null; do
        if [ "${waited}" -ge "${limit}" ]; then
            kill "${pid}" 2>/dev/null || true
            sleep 1
            kill -9 "${pid}" 2>/dev/null || true
            wait "${pid}" 2>/dev/null || true
            rm -f "${outfile}"
            return 124
        fi
        sleep 1
        waited=$((waited + 1))
    done
    wait "${pid}"
    rc=$?
    cat "${outfile}"
    rm -f "${outfile}"
    return "${rc}"
}

test_version() {
    local out
    out="$(run_bounded 30 run_clean "${WORKDIR}/home" --version 2>&1 || true)"
    if [[ "${out}" =~ ^opencode\ v([0-9A-Za-z._+-]+)$ ]] && \
       [ "${BASH_REMATCH[1]}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: ${APP_NAME} reports version ${EXPECTED_VERSION}"
        return 0
    fi
    echo "FAIL: expected '${APP_NAME} v${EXPECTED_VERSION}', got '${out}'"
    return 1
}

test_debug_paths() {
    local home="${WORKDIR}/home"
    local out expected
    mkdir -p "${home}"
    out="$(run_bounded 30 run_clean "${home}" debug paths data 2>&1 || true)"
    expected="${home}/.local/share/opencode"
    if [ "${out}" = "${expected}" ] && [ -d "${out}" ]; then
        echo "PASS: debug paths data resolves and creates ${out}"
        return 0
    fi
    echo "FAIL: expected data path '${expected}', got '${out}'"
    return 1
}

test_debug_config() {
    local home="${WORKDIR}/home"
    local cfg="${home}/.config/opencode/opencode.json"
    local out
    mkdir -p "${home}/.config/opencode"
    printf '%s\n' '{"model":"openai/gpt-5"}' > "${cfg}"
    out="$(run_bounded 30 run_clean "${home}" --standalone debug config 2>&1 || true)"
    if printf '%s\n' "${out}" | grep -qF "\"path\": \"${cfg}\"" && \
       printf '%s\n' "${out}" | grep -qF '"providerID": "openai"' && \
       printf '%s\n' "${out}" | grep -qF '"model": "gpt-5"'; then
        echo "PASS: debug config loads model from ${cfg}"
        return 0
    fi
    echo "FAIL: unexpected debug config output: $(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

main() {
    if [ ! -x "${APP_BIN}" ]; then
        echo "FATAL: opencode binary not found"
        return 1
    fi
    WORKDIR="$(mktemp -d)"
    local failures=0
    test_version     || failures=$((failures + 1))
    test_debug_paths  || failures=$((failures + 1))
    test_debug_config || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
