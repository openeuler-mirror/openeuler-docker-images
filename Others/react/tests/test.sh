#!/bin/bash
# KunpengTest functional test for openeuler/react.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# The Dockerfile installs the `react` npm package globally:
#     RUN npm install -g react@${VERSION}
# React is a UI library, not a CLI (its package.json declares no "bin"), so no
# `react` executable exists; it is consumed from Node via require(). The base
# image is openeuler/npmjs, so `node` and `npm` are both present. npm's global
# module root is put on NODE_PATH so require('react') resolves it.
#
# Version evidence (level 1): real package metadata. The version is read from
# the installed react package metadata (require('react/package.json').version)
# and compared exactly against EXPECTED_VERSION.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="react"
WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

GLOBAL_ROOT="$(npm root -g 2>/dev/null || true)"
if [ -n "${GLOBAL_ROOT}" ]; then
    export NODE_PATH="${GLOBAL_ROOT}${NODE_PATH:+:${NODE_PATH}}"
fi

test_version() {
    local out
    if [ -z "${GLOBAL_ROOT}" ] || [ ! -d "${GLOBAL_ROOT}/react" ]; then
        printf 'FAIL: react package not installed under npm global root\n'
        return 1
    fi
    out="$(node -p "require('react/package.json').version" 2>/dev/null || true)"
    if [ "${out}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact react version %s\n' "${out}"
        return 0
    fi
    printf 'FAIL: expected react version %s, got <%s>\n' "${EXPECTED_VERSION}" "${out}"
    return 1
}

test_core_function() {
    local script out
    if [ -z "${GLOBAL_ROOT}" ] || [ ! -d "${GLOBAL_ROOT}/react" ]; then
        printf 'FAIL: react package not installed under npm global root\n'
        return 1
    fi
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/react-test.XXXXXX")"
    script="${WORKDIR}/react-core.js"
    cat > "${script}" <<'JS'
'use strict'

function assert(condition, message) {
  if (!condition) {
    throw new Error(message)
  }
}

const React = require('react')

assert(typeof React.version === 'string' && React.version.length > 0, 'React.version missing')

const el = React.createElement('div', { id: 'probe' }, 'react-probe-ok')
assert(el.type === 'div', 'element type mismatch')
assert(el.props.id === 'probe', 'element props.id mismatch')
assert(el.props.children === 'react-probe-ok', 'element children mismatch')
assert(React.isValidElement(el), 'isValidElement returned false')

const cloned = React.cloneElement(el, { className: 'cloned' })
assert(cloned.props.className === 'cloned', 'cloneElement className mismatch')
assert(cloned.props.id === 'probe', 'cloneElement lost original prop')

const Ctx = React.createContext('default')
const provider = React.createElement(Ctx.Provider, { value: 42 }, null)
assert(React.isValidElement(provider), 'createContext Provider is not a valid element')
assert(provider.type === Ctx.Provider, 'createContext Provider type mismatch')

assert(React.isValidElement(React.createElement(React.Fragment, {}, 'fragment')), 'Fragment element invalid')

process.stdout.write('REACT_PROBE_OK\n')
JS

    out="$(node "${script}" 2>&1 || true)"
    if [ "${out}" = "REACT_PROBE_OK" ]; then
        printf 'PASS: createElement/cloneElement/createContext/isValidElement round-trip\n'
        return 0
    fi
    printf 'FAIL: react core probe: %s\n' "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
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