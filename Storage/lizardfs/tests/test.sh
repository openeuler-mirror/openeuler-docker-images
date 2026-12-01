#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# The image builds LizardFS directly from the upstream `lizardfs/lizardfs`
# master branch (the Dockerfile runs `git clone` without checking out the
# `v3.12.0` tag) and `./configure` does not enable ENABLE_OFFICIAL_BUILD, so
# `mfsmaster -v` reports a devel build string (e.g. `version: <X.Y.Z>-devel-<sha>`)
# rather than a release semantic version. There is therefore no exact
# `EXPECTED_VERSION` match to assert here; the version is verified by the
# pipeline against the upstream tag / commit / artifact evidence.
#
# CI runs this file inside the image under test with `--entrypoint bash` and the
# script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
MASTER_PID=""

cleanup() {
    if [ -n "${MASTER_PID}" ] && kill -0 "${MASTER_PID}" 2>/dev/null; then
        kill "${MASTER_PID}" 2>/dev/null || true
        wait "${MASTER_PID}" 2>/dev/null || true
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

find_bin() {
    local name="$1" p
    if command -v "${name}" 2>/dev/null; then
        return 0
    fi
    for p in /sbin/${name} /usr/sbin/${name} /bin/${name} /usr/bin/${name} \
             /usr/local/sbin/${name} /usr/local/bin/${name}; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_master_service() {
    local mfsmaster admin cfg exports data_dir metadata status_out rc ready i

    mfsmaster="$(find_bin mfsmaster)" || {
        printf 'FATAL: mfsmaster binary not found\n'
        return 1
    }
    admin="$(find_bin lizardfs-admin)" || {
        printf 'FATAL: lizardfs-admin binary not found\n'
        return 1
    }

    WORKDIR="$(mktemp -d)" || {
        printf 'FATAL: cannot create temporary working directory\n'
        return 1
    }
    data_dir="${WORKDIR}/data"
    cfg="${WORKDIR}/mfsmaster.cfg"
    exports="${WORKDIR}/mfsexports.cfg"
    metadata="${data_dir}/metadata.mfs"
    mkdir -p "${data_dir}"

    # Access-control file must exist and be non-empty for the master to start.
    printf '* / rw,alldirs,maproot=0\n' > "${exports}"

    # Empty metadata marker; the master replaces it with a real metadata image.
    printf 'MFSM NEWMETADATA 1\nEMPTY METADATA FILE\n' > "${metadata}"

    # Build image creates no `lizardfs` account, so run as root.
    printf 'DATA_PATH = %s\n' "${data_dir}" > "${cfg}"
    printf 'EXPORTS_FILENAME = %s\n' "${exports}" >> "${cfg}"
    printf 'WORKING_USER = root\n' >> "${cfg}"
    printf 'WORKING_GROUP = root\n' >> "${cfg}"
    printf 'PERSONALITY = master\n' >> "${cfg}"

    "${mfsmaster}" -c "${cfg}" -d start >"${WORKDIR}/master.log" 2>&1 &
    MASTER_PID=$!

    ready=0
    for ((i = 0; i < 30; i++)); do
        if ! kill -0 "${MASTER_PID}" 2>/dev/null; then
            printf 'FAIL: mfsmaster exited during startup\n'
            return 1
        fi
        status_out="$("${admin}" metadataserver-status 127.0.0.1 9421 2>&1)"
        rc=$?
        if [ "${rc}" -eq 0 ] && printf '%s\n' "${status_out}" | grep -q 'server status: running'; then
            ready=1
            break
        fi
        sleep 1
    done

    if [ "${ready}" -ne 1 ]; then
        printf 'FAIL: master not serving client protocol: %s\n' \
            "$(printf '%s' "${status_out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi

    if grep -aq 'MFSM NEW' "${metadata}"; then
        printf 'FAIL: metadata.mfs still contains the empty marker\n'
        return 1
    fi

    printf 'PASS: mfsmaster initialized empty metadata and answered lizardfs-admin status\n'

    kill "${MASTER_PID}" 2>/dev/null || true
    wait "${MASTER_PID}" 2>/dev/null || true
    MASTER_PID=""
    return 0
}

main() {
    local failures=0
    test_master_service || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"