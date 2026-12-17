#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="opencode"
WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

run_opencode() {
    local root="$1"
    shift
    env -i \
        PATH="${PATH}" \
        HOME="${root}/home" \
        XDG_DATA_HOME="${root}/xdgdata" \
        XDG_CACHE_HOME="${root}/xdgcache" \
        XDG_CONFIG_HOME="${root}/xdgconfig" \
        XDG_STATE_HOME="${root}/xdgstate" \
        TMPDIR="${root}/tmp" \
        NO_COLOR=1 \
        TERM=dumb \
        "${BINARY}" "$@"
}

test_version() {
    local out rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}"
        return 1
    fi

    if out="$(run_opencode "${WORKDIR}" --version 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: opencode --version exited %s: %s\n' "${rc}" "${out//$'\n'/ }"
        return 1
    fi

    if [ "${out}" != "opencode v${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<opencode v%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${out//$'\n'/ }"
        return 1
    fi

    printf 'PASS: exact version output: %s\n' "${out}"
    return 0
}

test_debug_paths() {
    local out rc
    local home_p="" data_p="" cache_p="" config_p="" state_p=""
    local tmp_p="" bin_p="" log_p="" repos_p="" db_p=""
    local key value dir

    if out="$(run_opencode "${WORKDIR}" debug paths 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: opencode debug paths exited %s: %s\n' "${rc}" "${out//$'\n'/ }"
        return 1
    fi

    while read -r key value; do
        [ -n "${key}" ] || continue
        case "${key}" in
            home)   home_p="${value}" ;;
            data)   data_p="${value}" ;;
            cache)  cache_p="${value}" ;;
            config) config_p="${value}" ;;
            state)  state_p="${value}" ;;
            tmp)    tmp_p="${value}" ;;
            bin)    bin_p="${value}" ;;
            log)    log_p="${value}" ;;
            repos)  repos_p="${value}" ;;
            db)     db_p="${value}" ;;
            *)
                printf 'FAIL: unexpected debug paths key: %s\n' "${key}"
                return 1
                ;;
        esac
    done <<< "${out}"

    if [ "${home_p}" != "${WORKDIR}/home" ] ||
       [ "${data_p}" != "${WORKDIR}/xdgdata/opencode" ] ||
       [ "${cache_p}" != "${WORKDIR}/xdgcache/opencode" ] ||
       [ "${config_p}" != "${WORKDIR}/xdgconfig/opencode" ] ||
       [ "${state_p}" != "${WORKDIR}/xdgstate/opencode" ] ||
       [ "${tmp_p}" != "${WORKDIR}/tmp/opencode" ] ||
       [ "${bin_p}" != "${WORKDIR}/xdgcache/opencode/bin" ] ||
       [ "${log_p}" != "${WORKDIR}/xdgdata/opencode/log" ] ||
       [ "${repos_p}" != "${WORKDIR}/xdgdata/opencode/repos" ] ||
       [ "${db_p}" != "${WORKDIR}/xdgdata/opencode/opencode.db" ]; then
        printf 'FAIL: unexpected debug paths output: %s\n' "${out//$'\n'/ }"
        return 1
    fi

    for dir in \
        "${WORKDIR}/xdgdata/opencode" \
        "${WORKDIR}/xdgcache/opencode/bin" \
        "${WORKDIR}/xdgdata/opencode/log" \
        "${WORKDIR}/xdgdata/opencode/repos" \
        "${WORKDIR}/xdgconfig/opencode" \
        "${WORKDIR}/xdgstate/opencode" \
        "${WORKDIR}/tmp/opencode"; do
        if [ ! -d "${dir}" ]; then
            printf 'FAIL: expected directory was not created: %s\n' "${dir}"
            return 1
        fi
    done

    printf 'PASS: opencode debug paths resolves XDG paths and creates directories\n'
    return 0
}

test_config_roundtrip() {
    local cfg_dir="${WORKDIR}/xdgconfig/opencode"
    local cfg_file="${cfg_dir}/opencode.json"
    local out rc

    mkdir -p "${cfg_dir}"
    printf '%s\n' '{"$schema":"https://opencode.ai/config.json","username":"opencode-test-user","model":"test-provider/test-model"}' > "${cfg_file}"

    if out="$(run_opencode "${WORKDIR}" debug config 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: opencode debug config exited %s: %s\n' "${rc}" "${out//$'\n'/ }"
        return 1
    fi

    if [[ "${out}" != *"${cfg_file}"* ]] ||
       [[ "${out}" != *'"username": "opencode-test-user"'* ]] ||
       [[ "${out}" != *'"providerID": "test-provider"'* ]] ||
       [[ "${out}" != *'"model": "test-model"'* ]]; then
        printf 'FAIL: resolved config does not reflect written config file: %s\n' "${out//$'\n'/ }"
        return 1
    fi

    printf 'PASS: opencode debug config reads user configuration file\n'
    return 0
}

test_completions() {
    local out rc

    if out="$(run_opencode "${WORKDIR}" --completions bash 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: opencode --completions bash exited %s: %s\n' "${rc}" "${out//$'\n'/ }"
        return 1
    fi

    if [[ "${out}" != *"###-begin-opencode-completions-###"* ]] ||
       [[ "${out}" != *"###-end-opencode-completions-###"* ]]; then
        printf 'FAIL: unexpected bash completion script output\n'
        return 1
    fi

    printf 'PASS: opencode --completions bash emits completion script\n'
    return 0
}

main() {
    local failures=0

    if ! WORKDIR="$(mktemp -d)"; then
        printf 'FATAL: mktemp -d failed\n'
        return 1
    fi
    WORKDIR="$(cd "${WORKDIR}" && pwd -P)"
    mkdir -p \
        "${WORKDIR}/home" \
        "${WORKDIR}/xdgdata" \
        "${WORKDIR}/xdgcache" \
        "${WORKDIR}/xdgconfig" \
        "${WORKDIR}/xdgstate" \
        "${WORKDIR}/tmp" \
        "${WORKDIR}/work"
    cd "${WORKDIR}/work"

    test_version || failures=$((failures + 1))
    test_debug_paths || failures=$((failures + 1))
    test_config_roundtrip || failures=$((failures + 1))
    test_completions || failures=$((failures + 1))

    if [ "${failures}" -ne 0 ]; then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
