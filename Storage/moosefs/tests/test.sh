#!/bin/bash

# KunpengTest functional test for moosefs.
#
# The image builds MooseFS from source via linux_build.sh (./configure && make,
# no "make install"), so the compiled binaries live inside /moosefs/<module>/.
# The metadata server (mfsmaster) exposes its real MFS wire protocol on the
# client port 9421. This test asserts the exact version reported by
# "mfsmaster -v" and then boots a single-node master from an empty metadata
# file and verifies, over the real network protocol, that it answers an
# ANTOAN_GET_VERSION request with the expected version.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

MASTER_BIN="/moosefs/mfsmaster/mfsmaster"
MASTER_PORT=9421

WORKDIR=""
MASTER_PID=""

cleanup() {
    if [ -n "${MASTER_PID}" ]; then
        kill "${MASTER_PID}" 2>/dev/null
        local i=0
        while kill -0 "${MASTER_PID}" 2>/dev/null && [ "${i}" -lt 10 ]; do
            sleep 1
            i=$((i + 1))
        done
        kill -9 "${MASTER_PID}" 2>/dev/null
        wait "${MASTER_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# MooseFS reports "major.minor.patch-release" (e.g. "4.59.2-1"); EXPECTED_VERSION
# carries only "major.minor.patch", so the RPM-style "-release" suffix is stripped
# before the exact comparison.
version_matches() {
    local base="${1%-*}"
    [ -n "${base}" ] && [ "${base}" = "${EXPECTED_VERSION}" ]
}

hex_to_ascii() {
    local h="$1" out="" i
    for (( i = 0 ; i < ${#h} ; i += 2 )); do
        out="${out}\\x${h:i:2}"
    done
    printf '%b' "${out}"
}

# One bounded ANTOAN_GET_VERSION request/response round-trip against the master
# client port. Writes "<resp-header-hex> <resp-data-hex>" to $2 on success.
query_master_version() {
    local port="$1" resp_file="$2" hdr data len qpid i
    : > "${resp_file}"
    (
        if exec 3<>"/dev/tcp/127.0.0.1/${port}" 2>/dev/null; then
            printf '\x00\x00\x00\x0a\x00\x00\x00\x00' >&3
            hdr="$(dd bs=8 count=1 <&3 2>/dev/null | od -An -tx1 | tr -d ' \n')"
            if [ "${#hdr}" -eq 16 ]; then
                len=$((16#${hdr:8:8}))
                if [ "${len}" -ge 5 ] && [ "${len}" -le 64 ]; then
                    data="$(dd bs=1 count="${len}" <&3 2>/dev/null | od -An -tx1 | tr -d ' \n')"
                    printf '%s %s\n' "${hdr}" "${data}"
                fi
            fi
        fi
    ) >"${resp_file}" 2>/dev/null &
    qpid=$!
    i=0
    while kill -0 "${qpid}" 2>/dev/null && [ "${i}" -lt 5 ]; do
        sleep 1
        i=$((i + 1))
    done
    if kill -0 "${qpid}" 2>/dev/null; then
        kill "${qpid}" 2>/dev/null
        wait "${qpid}" 2>/dev/null
        return 1
    fi
    wait "${qpid}" 2>/dev/null
    [ -s "${resp_file}" ] || return 1
    return 0
}

test_version() {
    local out verstr oneline
    if [ ! -x "${MASTER_BIN}" ]; then
        printf 'FAIL: %s not found or not executable\n' "${MASTER_BIN}"
        return 1
    fi
    out="$("${MASTER_BIN}" -v 2>&1 || true)"
    verstr="${out#version: }"
    if [ "${verstr}" = "${out}" ]; then
        oneline="${out//$'\n'/ }"
        printf 'FAIL: unexpected version output: %s\n' "${oneline:0:200}"
        return 1
    fi
    verstr="${verstr%% *}"
    if version_matches "${verstr}"; then
        printf 'PASS: mfsmaster reports version %s\n' "${verstr}"
        return 0
    fi
    printf 'FAIL: expected version %s, got %s\n' "${EXPECTED_VERSION}" "${verstr}"
    return 1
}

test_master() {
    local data_dir cfg_file resp_file resp hdr data cmd verstr
    local i ready=0

    if [ ! -x "${MASTER_BIN}" ]; then
        printf 'FAIL: %s not found or not executable\n' "${MASTER_BIN}"
        return 1
    fi

    WORKDIR="$(mktemp -d)"
    data_dir="${WORKDIR}/data"
    mkdir -p "${data_dir}"
    cfg_file="${WORKDIR}/mfsmaster.cfg"
    resp_file="${WORKDIR}/resp.bin"

    cat > "${cfg_file}" <<EOF
DATA_PATH = ${data_dir}
EXPORTS_FILENAME = ${WORKDIR}/mfsexports.cfg
TOPOLOGY_FILENAME = ${WORKDIR}/mfstopology.cfg
WORKING_USER = root
WORKING_GROUP = root
EOF
    printf '* / rw,alldirs,maproot=0\n' > "${WORKDIR}/mfsexports.cfg"
    : > "${WORKDIR}/mfstopology.cfg"
    printf 'MFSM NEWMETADATA 1\nEMPTY METADATA FILE\n' > "${data_dir}/metadata.mfs"

    "${MASTER_BIN}" -f -c "${cfg_file}" > "${WORKDIR}/master.log" 2>&1 &
    MASTER_PID=$!

    for (( i = 1 ; i <= 30 ; i++ )); do
        if query_master_version "${MASTER_PORT}" "${resp_file}"; then
            resp="$(cat "${resp_file}")"
            hdr="${resp%% *}"
            data="${resp#* }"
            cmd=$((16#${hdr:0:8}))
            if [ "${cmd}" -eq 11 ]; then
                verstr="$(hex_to_ascii "${data:8}")"
                if version_matches "${verstr}"; then
                    ready=1
                    break
                fi
            fi
        fi
        if ! kill -0 "${MASTER_PID}" 2>/dev/null; then
            break
        fi
        sleep 1
    done

    if [ "${ready}" -ne 1 ]; then
        printf 'FAIL: master did not answer version request on port %s (reported: %s)\n' \
            "${MASTER_PORT}" "${verstr:-none}"
        return 1
    fi

    printf 'PASS: master serves MFS protocol on port %s and reports version %s\n' \
        "${MASTER_PORT}" "${verstr}"
    return 0
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_master || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"