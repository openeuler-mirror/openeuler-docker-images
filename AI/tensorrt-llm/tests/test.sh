#!/bin/bash
# KunpengTest functional test for tensorrt-llm (version only).
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# The only case asserts that tensorrt-llm reports exactly ${EXPECTED_VERSION}.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="tensorrt-llm"

find_bin() {
    local name="$1" p
    command -v "${name}" 2>/dev/null && return 0
    for p in /usr/local/bin/"${name}" /usr/bin/"${name}" /bin/"${name}" \
             /usr/local/sbin/"${name}" /usr/sbin/"${name}" /sbin/"${name}" \
             /opt/*/bin/"${name}" /opt/*/*/bin/"${name}" \
             /usr/local/*/bin/"${name}" /usr/*/bin/"${name}"; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

app_version_output() {
    local f d b
    for f in /usr/local/python*/lib/python*/site-packages/tensorrt_llm/version.py \
             /usr/local/lib/python*/site-packages/tensorrt_llm/version.py; do
        [ -f "${f}" ] || continue
        grep -m1 '__version__' "${f}" 2>/dev/null && return 0
    done
    for d in /usr/local/python*/lib/python*/site-packages/tensorrt_llm-*.dist-info \
             /usr/local/lib/python*/site-packages/tensorrt_llm-*.dist-info; do
        [ -d "${d}" ] || continue
        b="${d##*/}"
        b="${b#tensorrt_llm-}"
        printf '%s
' "${b%.dist-info}"
        return 0
    done
    return 1
}

version_matches() {
    local token="$1" part expected
    token="${token#v}"; token="${token#V}"
    expected="${EXPECTED_VERSION#v}"; expected="${expected#V}"
    [ "${token}" = "${expected}" ] && return 0
    while IFS= read -r part; do
        [ -n "${part}" ] || continue
        part="${part#v}"; part="${part#V}"
        [ "${part}" = "${expected}" ] && return 0
    done < <(printf '%s\n' "${token}" | tr '/-' '\n')
    if [[ "${token}" =~ ^([0-9]+(\.[0-9A-Za-z]+)+) ]] && [ "${BASH_REMATCH[1]}" = "${expected}" ]; then
        return 0
    fi
    return 1
}

test_version() {
    local out token
    out="$(app_version_output 2>&1 || true)"
    if [ -z "${out}" ]; then
        printf 'FAIL: %s produced no version output\n' "${APP_NAME}"
        return 1
    fi
    for token in $(printf '%s\n' "${out}" | tr -c 'A-Za-z0-9._+-' ' '); do
        if version_matches "${token}"; then
            printf 'PASS: %s reports version %s\n' "${APP_NAME}" "${EXPECTED_VERSION}"
            return 0
        fi
    done
    printf 'FAIL: expected %s version %s, got: %s\n' "${APP_NAME}" "${EXPECTED_VERSION}" \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
