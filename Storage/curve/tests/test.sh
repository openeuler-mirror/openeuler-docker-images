#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Functional test for Curve (opencurve/curve), built from source by this image.
#
# CI runs this file inside the image under test with `--entrypoint bash` and the
# script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# Version evidence: the Dockerfile clones opencurve/curve and checks out the
# immutable commit pinned below, then mk-tar.sh compiles it. This commit is not
# tagged with the semantic version named by the image directory, and the final
# image carries no curve binary that prints a release version (the version
# string injected by mk-tar.sh resolves to "9.9.9+<commit>" because the checkout
# is not on a version tag). There is therefore no exact EXPECTED_VERSION to
# compare inside the image; this script verifies the immutable build identifier
# (the checkout commit) and the pipeline cross-checks it against upstream tag /
# commit evidence. The guard below only enforces that EXPECTED_VERSION is set.
#
# The build keeps the upstream source tree and the Go etcd client that
# mk-tar.sh compiles from thirdparties/etcdclient. The functional case
# exercises that compiled curve client against a real etcd server built from
# the etcd sources vendored in the same tree (put -> get -> delete).

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

CURVE_SRC="/opt/curve"
ETCD_CLIENT_DIR="${CURVE_SRC}/thirdparties/etcdclient"
PINNED_COMMIT="0897e58fcec3c788d52e1f391592a2c9f6bdc8f6"

WORKDIR=""
ETCD_PID=""

cleanup() {
    if [ -n "${ETCD_PID}" ] && kill -0 "${ETCD_PID}" 2>/dev/null; then
        kill "${ETCD_PID}" 2>/dev/null
        wait "${ETCD_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_source_provenance() {
    local head

    if ! command -v git >/dev/null 2>&1; then
        echo "FAIL: git is not available to read the curve source provenance"
        return 1
    fi
    if [ ! -d "${CURVE_SRC}/.git" ]; then
        echo "FAIL: curve source checkout ${CURVE_SRC}/.git is missing"
        return 1
    fi
    if [ ! -f "${CURVE_SRC}/mk-tar.sh" ] || \
       [ ! -f "${CURVE_SRC}/src/common/curve_version.cpp" ]; then
        echo "FAIL: curve source marker files are missing under ${CURVE_SRC}"
        return 1
    fi

    head="$(git -C "${CURVE_SRC}" rev-parse HEAD 2>/dev/null)"
    if [ -z "${head}" ]; then
        echo "FAIL: cannot read the curve source HEAD commit"
        return 1
    fi

    if [ "${head}" = "${PINNED_COMMIT}" ]; then
        echo "PASS: curve source is checked out at pinned upstream commit ${head}"
        return 0
    fi

    echo "FAIL: expected curve source commit ${PINNED_COMMIT}, got ${head}"
    return 1
}

build_etcd() {
    local go_bin

    go_bin="${ETCD_CLIENT_DIR}/tmp/go/bin/go"
    if [ ! -x "${go_bin}" ]; then
        return 1
    fi
    if [ ! -d "${ETCD_CLIENT_DIR}/tmp/gosrc/src/go.etcd.io/etcd" ]; then
        return 1
    fi

    export GOROOT="${ETCD_CLIENT_DIR}/tmp/go"
    export GOPATH="${ETCD_CLIENT_DIR}/tmp/gosrc"
    export GO111MODULE=off
    export GOCACHE="${WORKDIR}/gocache"

    (
        cd "${GOPATH}/src/go.etcd.io/etcd" &&
        "${go_bin}" build -o "${WORKDIR}/etcd" .
    ) >"${WORKDIR}/etcd-build.log" 2>&1
}

compile_probe() {
    cp "${ETCD_CLIENT_DIR}/libetcdclient.h" "${WORKDIR}/libetcdclient.h" || return 1

    cat >"${WORKDIR}/probe.c" <<'PROBE_EOF'
#include <stdio.h>
#include <string.h>
#include "libetcdclient.h"

int main(int argc, char **argv) {
    struct EtcdConf conf;
    int klen, vlen;
    unsigned int rc;
    struct EtcdClientGet_return got;

    if (argc < 3) {
        fprintf(stderr, "usage: %s key value\n", argv[0]);
        return 1;
    }

    conf.Endpoints = (char *)"127.0.0.1:2379";
    conf.len = (int)strlen(conf.Endpoints);
    conf.DialTimeout = 1000;

    rc = NewEtcdClientV3(conf);
    if (rc != EtcdOK) {
        fprintf(stderr, "connect rc=%u\n", rc);
        return 2;
    }

    klen = (int)strlen(argv[1]);
    vlen = (int)strlen(argv[2]);

    rc = EtcdClientPut(3000, argv[1], argv[2], klen, vlen);
    if (rc != EtcdOK) {
        fprintf(stderr, "put rc=%u\n", rc);
        EtcdCloseClient();
        return 3;
    }

    got = EtcdClientGet(3000, argv[1], klen);
    if (got.r0 != EtcdOK) {
        fprintf(stderr, "get rc=%u\n", got.r0);
        EtcdCloseClient();
        return 4;
    }

    printf("%.*s\n", (int)got.r2, got.r1);

    rc = EtcdClientDelete(3000, argv[1], klen);
    if (rc != EtcdOK) {
        fprintf(stderr, "delete rc=%u\n", rc);
        EtcdCloseClient();
        return 5;
    }

    EtcdCloseClient();
    return 0;
}
PROBE_EOF

    gcc -o "${WORKDIR}/probe" "${WORKDIR}/probe.c" \
        -I"${WORKDIR}" -L"${ETCD_CLIENT_DIR}" -letcdclient \
        -Wl,-rpath,"${ETCD_CLIENT_DIR}" >"${WORKDIR}/probe-build.log" 2>&1
}

test_etcd_client_roundtrip() {
    local key value out rc i ready

    if [ ! -f "${ETCD_CLIENT_DIR}/libetcdclient.so" ] || \
       [ ! -f "${ETCD_CLIENT_DIR}/libetcdclient.h" ]; then
        echo "FAIL: compiled curve etcd client is missing under ${ETCD_CLIENT_DIR}"
        return 1
    fi
    if ! command -v gcc >/dev/null 2>&1; then
        echo "FAIL: gcc is not available to link against the curve etcd client"
        return 1
    fi

    if ! build_etcd; then
        echo "FAIL: could not build etcd from the etcd sources vendored in the curve tree"
        return 1
    fi
    if ! compile_probe; then
        echo "FAIL: could not compile a probe against curve libetcdclient"
        return 1
    fi

    key="kunpengtest-curve-key-$$"
    value="kunpengtest-curve-value-$$"
    mkdir -p "${WORKDIR}/etcd-data"

    case "$(uname -m)" in
        aarch64|arm64) export ETCD_UNSUPPORTED_ARCH=arm64 ;;
    esac

    "${WORKDIR}/etcd" --name kt --data-dir "${WORKDIR}/etcd-data" \
        --listen-client-urls http://127.0.0.1:2379 \
        --advertise-client-urls http://127.0.0.1:2379 \
        --listen-peer-urls http://127.0.0.1:2380 \
        --initial-advertise-peer-urls http://127.0.0.1:2380 \
        --initial-cluster kt=http://127.0.0.1:2380 \
        --initial-cluster-state new >"${WORKDIR}/etcd.log" 2>&1 &
    ETCD_PID=$!

    ready=0
    for i in $(seq 1 20); do
        if ! kill -0 "${ETCD_PID}" 2>/dev/null; then
            echo "FAIL: etcd exited before serving client requests"
            return 1
        fi
        out="$("${WORKDIR}/probe" "${key}" "${value}" 2>>"${WORKDIR}/probe.err")"
        rc=$?
        if [ "${rc}" -eq 0 ]; then
            ready=1
            break
        fi
        sleep 1
    done

    if [ "${ready}" -ne 1 ]; then
        echo "FAIL: curve etcd client could not complete a round-trip within 20s"
        return 1
    fi

    if [ "${out}" = "${value}" ]; then
        echo "PASS: curve etcd client persisted and read back the written value"
        return 0
    fi

    echo "FAIL: curve etcd client returned '${out}' instead of '${value}'"
    return 1
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d)"
    if [ -z "${WORKDIR}" ] || [ ! -d "${WORKDIR}" ]; then
        echo "FATAL: cannot create a temporary working directory"
        return 1
    fi

    test_source_provenance       || failures=$((failures + 1))
    test_etcd_client_roundtrip   || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
