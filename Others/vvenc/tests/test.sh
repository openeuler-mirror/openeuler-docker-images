#!/bin/bash
# KunpengTest functional test for vvenc (Fraunhofer VVC/H.266 software encoder).
#
# CI executes this script inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# vvenc is a CLI encoder. The Dockerfile installs the vvencapp executable via
# `cmake --install` with prefix /usr/local, so vvencapp lands in /usr/local/bin.
# vvencapp --version prints "vvencapp version <X.Y.Z>" (see upstream
# vvencapp.cpp: msgApp(..., "vvencapp version %s\n", vvenc_get_version())), so
# the version case asserts the exact reported version against EXPECTED_VERSION.
# The functional case encodes a real YUV420p frame into an H.266/VVC bitstream
# and verifies the encoder returns 0 and produces a non-empty output file.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="vvencapp"

WORKDIR=""

cleanup() {
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

find_bin() {
    local name="$1" p
    command -v "${name}" 2>/dev/null && return 0
    for p in /usr/local/bin/"${name}" /usr/bin/"${name}" /bin/"${name}"; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_version() {
    local bin out
    bin="$(find_bin "${APP_NAME}" 2>/dev/null || true)"
    if [ -z "${bin}" ]; then
        printf 'FAIL: %s binary not found\n' "${APP_NAME}"
        return 1
    fi
    out="$("${bin}" --version 2>&1 || true)"
    if [ "${out}" = "vvencapp version ${EXPECTED_VERSION}" ]; then
        printf 'PASS: vvencapp reports exact version %s\n' "${EXPECTED_VERSION}"
        return 0
    fi
    printf 'FAIL: expected "vvencapp version %s", got: %s\n' \
        "${EXPECTED_VERSION}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

test_encode() {
    local bin rc logfile input outfile tailmsg
    bin="$(find_bin "${APP_NAME}" 2>/dev/null || true)"
    if [ -z "${bin}" ]; then
        printf 'FAIL: %s binary not found\n' "${APP_NAME}"
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/vvenc-test.XXXXXX")"
    input="${WORKDIR}/input.yuv"
    outfile="${WORKDIR}/output.266"
    logfile="${WORKDIR}/vvencapp.log"

    # 1920x1080 YUV420p = 1920*1080*1.5 = 3110400 bytes, matching the
    # documented usage in doc/image-info.yml.
    if ! dd if=/dev/zero of="${input}" bs=3110400 count=1 >/dev/null 2>&1; then
        printf 'FAIL: could not generate test YUV input\n'
        return 1
    fi

    "${bin}" -i "${input}" -s 1920x1080 -o "${outfile}" >"${logfile}" 2>&1
    rc=$?

    if [ "${rc}" -ne 0 ]; then
        tailmsg="$(tail -c 300 "${logfile}" 2>/dev/null | tr '\n' ' ')"
        printf 'FAIL: vvencapp encoding exited %s: %s\n' "${rc}" "${tailmsg}"
        return 1
    fi

    if [ ! -f "${outfile}" ] || [ ! -s "${outfile}" ]; then
        printf 'FAIL: vvencapp produced no non-empty bitstream output\n'
        return 1
    fi

    printf 'PASS: encoded 1920x1080 YUV420p frame to %s-byte H.266 bitstream\n' \
        "$(wc -c <"${outfile}" 2>/dev/null | tr -d ' ')"
    return 0
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_encode   || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
