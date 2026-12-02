#!/bin/bash
# KunpengTest functional test for bcache (bcache-tools).
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# bcache-tools ships three CLI tools installed by "make install" into
# ${PREFIX}/sbin (PREFIX=/usr): make-bcache, bcache-super-show and bcache.
#   - "bcache version" prints the compiled-in BCACHE_TOOLS_VERSION, the only
#     semantic version source, and is asserted exactly against EXPECTED_VERSION.
#   - make-bcache formats a backing device by writing a bcache superblock; it
#     opens its target with open(O_RDWR|O_EXCL) and never requires S_ISBLK, so a
#     regular file works. bcache-super-show reads that superblock back, giving a
#     real write/read data-path assertion without needing a block device.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

resolve_bin() {
    local name="$1" p found
    found="$(command -v "${name}" 2>/dev/null)" && { printf '%s\n' "${found}"; return 0; }
    for p in /usr/sbin /usr/bin /bin /sbin /usr/local/sbin /usr/local/bin; do
        if [ -x "${p}/${name}" ]; then
            printf '%s\n' "${p}/${name}"
            return 0
        fi
    done
    return 1
}

test_version() {
    local bcache_bin out
    bcache_bin="$(resolve_bin bcache 2>/dev/null)" || {
        printf 'FAIL: bcache binary not found in PATH or /usr/sbin\n'
        return 1
    }
    out="$("${bcache_bin}" version 2>&1)"
    if [ "${out}" = "bcache-tools ${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact version %s\n' "${out}"
        return 0
    fi
    printf 'FAIL: expected "bcache-tools %s", got "%s"\n' "${EXPECTED_VERSION}" "${out}"
    return 1
}

test_core_function() {
    local make_bcache_bin super_show_bin out show_out image os ss
    make_bcache_bin="$(resolve_bin make-bcache 2>/dev/null)" || :
    super_show_bin="$(resolve_bin bcache-super-show 2>/dev/null)" || :
    if [ -z "${make_bcache_bin}" ] || [ -z "${super_show_bin}" ]; then
        printf 'FAIL: make-bcache or bcache-super-show binary not found\n'
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/bcache-test.XXXXXX")"
    image="${WORKDIR}/backing.img"

    if ! dd if=/dev/zero of="${image}" bs=1M count=1 status=none 2>/dev/null; then
        printf 'FAIL: could not create backing image file\n'
        return 1
    fi

    if ! out="$("${make_bcache_bin}" -B "${image}" 2>&1)"; then
        os="$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        printf 'FAIL: make-bcache -B failed: %s\n' "${os}"
        return 1
    fi

    if ! show_out="$("${super_show_bin}" "${image}" 2>&1)"; then
        ss="$(printf '%s' "${show_out}" | tr '\n' ' ' | cut -c1-200)"
        printf 'FAIL: bcache-super-show failed: %s\n' "${ss}"
        return 1
    fi

    if [[ "${out}" == *"UUID:"* ]] && \
       [[ "${show_out}" == *"sb.magic"* ]] && \
       [[ "${show_out}" == *"[backing device]"* ]] && \
       [[ "${show_out}" == *"dev.uuid"* ]] && \
       [[ "${show_out}" == *"cset.uuid"* ]]; then
        printf 'PASS: make-bcache + bcache-super-show backing-device write/read round-trip\n'
        return 0
    fi

    os="$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-160)"
    ss="$(printf '%s' "${show_out}" | tr '\n' ' ' | cut -c1-160)"
    printf 'FAIL: unexpected superblock output; make-bcache=%s super-show=%s\n' "${os}" "${ss}"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"