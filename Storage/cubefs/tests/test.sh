#!/bin/bash
#
# KunpengTest functional test for CubeFS.
#
# CI runs this file inside the image under test with `--entrypoint bash` and the
# script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# The build (build/build.sh) injects the upstream git tag into
# github.com/cubefs/cubefs/proto.Version. Both cfs-server and cfs-cli expose it
# through their version output, so the semantic version is asserted exactly.
# The functional case starts a single-node CubeFS master from cfs-server in the
# foreground and exercises the real master HTTP admin API through cfs-cli.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

MASTER_PORT="17010"
RAFT_HEARTBEAT_PORT="17011"
RAFT_REPLICA_PORT="17013"
EXPORTER_PORT="17100"
CLUSTER_NAME="cubefs-kt"

WORKDIR=""
SERVER_PID=""
SERVER_BIN=""
CLI_BIN=""

cleanup() {
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
        SERVER_PID=""
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

find_bin() {
    local name="$1" p
    if command -v "${name}" >/dev/null 2>&1; then
        command -v "${name}"
        return 0
    fi
    for p in /usr/local/bin/"${name}" /usr/bin/"${name}" /bin/"${name}"; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_server_version() {
    local out version
    out="$("${SERVER_BIN}" -v 2>&1 || true)"
    version="$(printf '%s\n' "${out}" | sed -n 's/^Version[[:space:]]*:[[:space:]]*//p' | head -n 1 | tr -d '[:space:]')"
    version="${version#v}"

    if [ -n "${version}" ] && [ "${version}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: cfs-server reports exact version ${version}"
        return 0
    fi
    echo "FAIL: expected cfs-server version ${EXPECTED_VERSION}, got '${version}'"
    return 1
}

test_master_admin_api() {
    local out rc i ready conf home logs wal store warn
    ready=0

    if [ -z "${WORKDIR}" ] || [ ! -d "${WORKDIR}" ]; then
        WORKDIR="$(mktemp -d)" || {
            echo "FAIL: cannot create temporary directory"
            return 1
        }
    fi
    conf="${WORKDIR}/master.json"
    home="${WORKDIR}/home"
    logs="${WORKDIR}/logs"
    wal="${WORKDIR}/wal"
    store="${WORKDIR}/store"
    warn="${WORKDIR}/warn"

    mkdir -p "${home}" "${logs}" "${wal}" "${store}" "${warn}" || {
        echo "FAIL: cannot create master working directories"
        return 1
    }

    cat > "${home}/.cfs-cli.json" <<EOF
{"masterAddr":["127.0.0.1:${MASTER_PORT}"],"timeout":2}
EOF

    cat > "${conf}" <<EOF
{
  "role": "master",
  "ip": "127.0.0.1",
  "listen": "${MASTER_PORT}",
  "id": "1",
  "peers": "1:127.0.0.1:${MASTER_PORT}",
  "retainLogs": "20000",
  "logDir": "${logs}",
  "logLevel": "error",
  "walDir": "${wal}",
  "storeDir": "${store}",
  "warnLogDir": "${warn}",
  "heartbeatPort": "${RAFT_HEARTBEAT_PORT}",
  "replicaPort": "${RAFT_REPLICA_PORT}",
  "exporterPort": ${EXPORTER_PORT},
  "clusterName": "${CLUSTER_NAME}"
}
EOF

    HOME="${home}" "${SERVER_BIN}" -c "${conf}" -f >"${WORKDIR}/master.out" 2>&1 &
    SERVER_PID=$!

    for i in $(seq 1 30); do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            break
        fi
        out="$(HOME="${home}" "${CLI_BIN}" cluster info 2>&1)"
        rc=$?
        if [ "${rc}" -eq 0 ]; then
            ready=1
            break
        fi
        sleep 1
    done

    if [ "${ready}" -ne 1 ]; then
        echo "FAIL: CubeFS master did not answer cfs-cli cluster info within 30 attempts"
        return 1
    fi

    case "${out}" in
        *"[Cluster]"*) ;;
        *)
            echo "FAIL: cfs-cli cluster info output is missing the [Cluster] section"
            return 1
            ;;
    esac

    if printf '%s\n' "${out}" | grep -q "^  Cluster name[[:space:]]*: ${CLUSTER_NAME}$" &&
       printf '%s\n' "${out}" | grep -q "^  Master leader[[:space:]]*: 127.0.0.1:${MASTER_PORT}$"; then
        echo "PASS: master admin API returned cluster '${CLUSTER_NAME}' with leader 127.0.0.1:${MASTER_PORT}"
        return 0
    fi

    echo "FAIL: cluster info did not report the configured cluster name and leader"
    return 1
}

main() {
    local failures=0

    SERVER_BIN="$(find_bin cfs-server)" || {
        echo "FATAL: cfs-server binary not found in the image"
        return 1
    }
    CLI_BIN="$(find_bin cfs-cli)" || {
        echo "FATAL: cfs-cli binary not found in the image"
        return 1
    }

    test_server_version || failures=$((failures + 1))
    test_master_admin_api || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
