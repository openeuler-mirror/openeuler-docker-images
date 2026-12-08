#!/bin/bash

EXPECTED_VERSION="${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

ZK_HOME=""
SERVER_PID=""
WORKDIR=""

cleanup() {
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

find_zk_home() {
    local dir
    for dir in /tmp/apache-zookeeper-*-bin; do
        if [ -x "${dir}/bin/zkServer.sh" ]; then
            printf '%s\n' "${dir}"
            return 0
        fi
    done
    return 1
}

ensure_zk_home() {
    if [ -n "${ZK_HOME}" ] && [ -x "${ZK_HOME}/bin/zkServer.sh" ]; then
        return 0
    fi
    ZK_HOME="$(find_zk_home)" || return 1
    [ -x "${ZK_HOME}/bin/zkServer.sh" ]
}

zk_cli() {
    "${ZK_HOME}/bin/zkCli.sh" -server 127.0.0.1:2181 -timeout 10000 "$@"
}

probe_srvr() {
    local resp="" line
    if ! { exec 3<>/dev/tcp/127.0.0.1/2181; } 2>/dev/null; then
        return 1
    fi
    printf 'srvr' >&3
    while IFS= read -r -t 2 line <&3; do
        resp="${resp}${line}"$'\n'
    done
    exec 3<&-
    exec 3>&-
    printf '%s' "${resp}"
    case "${resp}" in
        *"Mode: standalone"*) return 0 ;;
    esac
    return 1
}

test_version() {
    local out line ver

    if ! ensure_zk_home; then
        printf 'FAIL: ZooKeeper distribution directory was not found under /tmp/apache-zookeeper-*-bin\n'
        return 1
    fi

    out="$("${ZK_HOME}/bin/zkServer.sh" version 2>/dev/null)"
    line=""
    while IFS= read -r ver; do
        case "${ver}" in
            "Apache ZooKeeper, version "*)
                line="${ver}"
                break
                ;;
        esac
    done <<< "${out}"

    if [ -z "${line}" ]; then
        printf 'FAIL: zkServer.sh version produced no ZooKeeper version line\n'
        return 1
    fi

    if [[ "${line}" =~ ^Apache\ ZooKeeper,\ version\ ([^[:space:]]+) ]]; then
        ver="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected ZooKeeper version output: %s\n' "${line}"
        return 1
    fi

    if [ "${ver}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: ZooKeeper version mismatch: expected=<%s> actual=<%s>\n' "${EXPECTED_VERSION}" "${ver}"
        return 1
    fi

    printf 'PASS: ZooKeeper reports exact version %s\n' "${ver}"
    return 0
}

test_core_function() {
    local srvr out n znode value

    if ! ensure_zk_home; then
        printf 'FAIL: ZooKeeper distribution directory was not found under /tmp/apache-zookeeper-*-bin\n'
        return 1
    fi

    WORKDIR="$(mktemp -d)" || {
        printf 'FAIL: could not create a temporary directory\n'
        return 1
    }

    "${ZK_HOME}/bin/zkServer.sh" start-foreground >"${WORKDIR}/server.log" 2>&1 &
    SERVER_PID=$!

    srvr=""
    for (( n = 0; n < 30; n++ )); do
        if srvr="$(probe_srvr 2>/dev/null)"; then
            break
        fi
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: ZooKeeper server exited before becoming ready\n'
            return 1
        fi
        sleep 1
    done

    case "${srvr}" in
        *"Mode: standalone"*) ;;
        *)
            printf 'FAIL: ZooKeeper did not answer srvr with Mode: standalone on 127.0.0.1:2181 within 30s\n'
            return 1
            ;;
    esac

    znode="/kunpengtest_$$_${RANDOM}"
    value="kunpengtest_value_$$_${RANDOM}"

    out="$(zk_cli create "${znode}" "${value}" 2>&1 || true)"
    case "${out}" in
        *"Created ${znode}"*) ;;
        *)
            printf 'FAIL: zkCli did not confirm creation of znode %s\n' "${znode}"
            return 1
            ;;
    esac

    out="$(zk_cli get "${znode}" 2>&1 || true)"
    if ! printf '%s\n' "${out}" | grep -Fxq -- "${value}"; then
        printf 'FAIL: zkCli get did not return the stored value for znode %s\n' "${znode}"
        return 1
    fi

    zk_cli delete "${znode}" >/dev/null 2>&1 || true

    printf 'PASS: ZooKeeper stored and returned znode %s in standalone mode on 2181\n' "${znode}"
    return 0
}

main() {
    local failures=0

    test_version       || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
