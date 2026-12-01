#!/bin/bash
# KunpengTest functional test for sheepdog.
#
# CI executes this file inside the image under test with `--entrypoint bash`
# and the script directory mounted read-only at /tmp/eptest (working directory
# is /tmp/eptest). The sheepdog service does NOT auto-start, so this script
# launches the `sheep` daemon itself, waits for it to become ready, and then
# exercises the real storage protocol via `dog` (the v1.0.x administrator
# utility; the `collie` name in some docs is a symlink to the same binary).
#
# Injected env vars: EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE,
# DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
SHEEP_PID=""

cleanup() {
    if [ -n "${SHEEP_PID}" ] && kill -0 "${SHEEP_PID}" 2>/dev/null; then
        kill "${SHEEP_PID}" 2>/dev/null || true
        wait "${SHEEP_PID}" 2>/dev/null || true
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

find_bin() {
    local name="$1" p
    command -v "${name}" 2>/dev/null && return 0
    for p in /usr/sbin/"${name}" /usr/bin/"${name}" \
             /usr/local/sbin/"${name}" /usr/local/bin/"${name}" \
             /sbin/"${name}" /bin/"${name}"; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_version() {
    local sheep_bin out ver
    if ! sheep_bin="$(find_bin sheep)"; then
        printf 'FAIL: sheep binary not found\n'
        return 1
    fi

    # `sheep -v` prints: "Sheepdog daemon version <PACKAGE_VERSION>".
    out="$("${sheep_bin}" -v 2>&1 || true)"
    ver="${out#Sheepdog daemon version }"
    if [ "${ver}" = "${out}" ]; then
        printf 'FAIL: unexpected sheep version output: %s\n' \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi

    # configure.ac computes PACKAGE_VERSION from `git describe --tags --dirty`;
    # the Dockerfile's own sha1.patch dirties the working tree, so the build
    # appends a `_dirty` marker (e.g. "1.0.1_dirty"). Strip that build marker
    # before the exact comparison against EXPECTED_VERSION.
    ver="${ver%_dirty}"
    if [ "${ver}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: sheep reports version %s\n' "${EXPECTED_VERSION}"
        return 0
    fi
    printf 'FAIL: expected version %s, got %s\n' "${EXPECTED_VERSION}" "${ver}"
    return 1
}

test_single_node_cluster() {
    local sheep_bin dog_bin store port vdi data out i ready
    if ! sheep_bin="$(find_bin sheep)"; then
        printf 'FAIL: sheep binary not found\n'
        return 1
    fi
    if ! dog_bin="$(find_bin dog)"; then
        printf 'FAIL: dog binary not found\n'
        return 1
    fi

    WORKDIR="$(mktemp -d)"
    store="${WORKDIR}/store"
    mkdir -p "${store}"
    port=7000
    vdi="kptestvol"
    data="sheepdog-e2e-0001"

    # Start the daemon in single-node (local cluster driver) foreground mode.
    "${sheep_bin}" "${store}" -c local -p "${port}" -f \
        >"${WORKDIR}/sheep.log" 2>&1 &
    SHEEP_PID=$!

    ready=0
    for ((i = 1; i <= 30; i++)); do
        if ! kill -0 "${SHEEP_PID}" 2>/dev/null; then
            break
        fi
        if "${dog_bin}" node list -a 127.0.0.1 -p "${port}" >/dev/null 2>&1; then
            ready=1
            break
        fi
        sleep 1
    done

    if [ "${ready}" -ne 1 ]; then
        printf 'FAIL: sheep daemon did not become ready within 30s\n'
        return 1
    fi

    # Format an empty cluster with a single copy (copies must not exceed the
    # single-node zone count, otherwise dog prompts interactively).
    if ! "${dog_bin}" cluster format -c 1 -a 127.0.0.1 -p "${port}" >/dev/null 2>&1; then
        printf 'FAIL: dog cluster format failed\n'
        return 1
    fi

    if ! "${dog_bin}" vdi create "${vdi}" 100M -a 127.0.0.1 -p "${port}" >/dev/null 2>&1; then
        printf 'FAIL: dog vdi create failed\n'
        return 1
    fi

    # Write a known payload into the VDI at offset 0, then read it back and
    # require an exact round-trip (exercises the object create/write/read path).
    if ! printf '%s' "${data}" | "${dog_bin}" vdi write "${vdi}" 0 "${#data}" \
            -a 127.0.0.1 -p "${port}" >/dev/null 2>&1; then
        printf 'FAIL: dog vdi write failed\n'
        return 1
    fi

    out="$("${dog_bin}" vdi read "${vdi}" 0 "${#data}" \
        -a 127.0.0.1 -p "${port}" 2>/dev/null || true)"
    if [ "${out}" != "${data}" ]; then
        printf 'FAIL: vdi read-back mismatch: want %s got %s\n' "${data}" "${out}"
        return 1
    fi

    printf 'PASS: single-node cluster formatted, VDI created and data read back\n'
    return 0
}

main() {
    local failures=0
    test_version            || failures=$((failures + 1))
    test_single_node_cluster || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"