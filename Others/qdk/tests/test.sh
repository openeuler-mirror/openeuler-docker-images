#!/bin/bash
# KunpengTest functional test for QDK (qbuild).
#
# QDK is a CLI/build tool; it has no long-running service. The image ships the
# qbuild script at /usr/share/QDK/bin (on PATH) plus the QDK project template at
# /usr/share/QDK/template. Two aspects are verified:
#   1. `qbuild --version` reports exactly ${EXPECTED_VERSION} (real version
#      output, printed by qbuild's own version() handler from QDK_VERSION).
#   2. A real QPKG package is built from the shipped template (core data path).

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

QBUILD_BIN="qbuild"
TEMPLATE_DIR="/usr/share/QDK/template"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out version
    if ! command -v "${QBUILD_BIN}" >/dev/null 2>&1; then
        echo "FATAL: ${QBUILD_BIN} not found in PATH"
        return 1
    fi
    out="$(${QBUILD_BIN} --version 2>&1 || true)"
    version="$(printf '%s\n' "${out}" | awk 'NF{print $NF; exit}')"
    if [ -n "${version}" ] && [ "${version}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: qbuild reports exact version ${version}"
        return 0
    fi
    echo "FAIL: expected qbuild version '${EXPECTED_VERSION}', got '$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)'"
    return 1
}

test_build_qpkg() {
    local workdir qpkg_files

    if ! command -v "${QBUILD_BIN}" >/dev/null 2>&1; then
        echo "FATAL: ${QBUILD_BIN} not found in PATH"
        return 1
    fi
    if [ ! -d "${TEMPLATE_DIR}" ]; then
        echo "FATAL: template directory ${TEMPLATE_DIR} not found"
        return 1
    fi

    workdir="$(mktemp -d "${TMPDIR:-/tmp}/qdk-test.XXXXXX")"
    WORKDIR="${workdir}"

    cp -r "${TEMPLATE_DIR}/." "${workdir}/" || true
    sed -i 's/^QPKG_NAME=""/QPKG_NAME="demo"/; s/^QPKG_AUTHOR=""/QPKG_AUTHOR="openEuler"/' "${workdir}/qpkg.cfg" || true

    if ! ( cd "${workdir}" && "${QBUILD_BIN}" >/dev/null 2>&1 ); then
        echo "FAIL: qbuild failed to build the demo QPKG package"
        return 1
    fi

    qpkg_files="$(ls "${workdir}"/build/demo_0.1*.qpkg 2>/dev/null || true)"
    if [ -n "${qpkg_files}" ]; then
        echo "PASS: qbuild produced demo QPKG package(s) under build/"
        return 0
    fi
    echo "FAIL: no demo_0.1*.qpkg package found under build/"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_build_qpkg || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"