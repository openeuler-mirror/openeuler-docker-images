#!/bin/bash
# KunpengTest functional test for KOBAS 9f48f2c (git snapshot, partial Py2->Py3 migration).
#
# CI executes this file inside the image under test with `--entrypoint bash`
# and the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name, e.g. "9f48f2c"), DOCKER_NAMESPACE,
# DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# KOBAS publishes no release tags; the image is pinned to a fixed commit
# (here 9f48f2c) and the commit is used as the image version. That commit is a
# "WIP: partial Py2->Py3 migration before fixes" snapshot whose setup.py still
# declares version='1.3.0'. The full annotation pipeline needs external
# KOBAS/BLAST databases the image does not ship, and several legacy modules
# (kobas.fasta, kobas.annot, kobas.ktree) are un-migrated Python 2 code that
# cannot even be imported under Python 3, so an end-to-end run cannot be
# exercised offline. We instead verify:
#   1. the exact installed package version from package metadata (1.3.0),
#   2. the core package modules import and are wired up,
#   3. the two migrated CLI scripts (pathfind.py / kobasinit.py) print usage.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="kobas"
# setup.py at the pinned commit declares version='1.3.0'. The image version
# (EXPECTED_VERSION) is the commit hash, which is not recorded inside the
# image, so we assert the package version baked into this snapshot instead.
PKG_VERSION="1.3.0"

cleanup() {
    :
}
trap cleanup EXIT

app_version_output() {
    python3 -c "import importlib.metadata; print(importlib.metadata.version('${APP_NAME}'))" 2>/dev/null
}

test_version() {
    local out
    out="$(app_version_output)"
    if [ -z "${out}" ]; then
        printf 'FAIL: could not read installed %s package version\n' "${APP_NAME}"
        return 1
    fi
    if [ "${out}" != "${PKG_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${PKG_VERSION}" "${out}"
        return 1
    fi
    printf 'PASS: installed %s package version: %s\n' "${APP_NAME}" "${out}"
}

# The Dockerfile's build-time smoke check imports exactly these four modules;
# re-assert them at runtime to prove the package is usable under Python 3.
test_imports() {
    local out rc
    out="$(python3 -c 'from kobas import config, dbutils, discover, exception' 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: core %s modules failed to import: %s\n' "${APP_NAME}" "${out}"
        return 1
    fi
    printf 'PASS: core %s modules import (config, dbutils, discover, exception)\n' \
        "${APP_NAME}"
}

# pathfind.py and kobasinit.py are the only per-task scripts that were
# migrated to Python 3 in this snapshot. Both print a "Usage: <name>" banner
# when invoked with -h (they exit non-zero because -h is not a recognized
# getopt flag in this WIP snapshot), so assert the banner rather than rc.
test_cli_commands() {
    local entry cmd marker out
    for entry in "pathfind.py:Usage: pathfind" \
                 "kobasinit.py:Usage: kobasinit"; do
        cmd="${entry%%:*}"
        marker="${entry#*:}"
        out="$("${cmd}" -h 2>&1)"
        case "${out}" in
            *"${marker}"*) ;;
            *)
                printf 'FAIL: %s -h output missing "%s"\n' "${cmd}" "${marker}"
                return 1
                ;;
        esac
    done
    printf 'PASS: pathfind.py / kobasinit.py print their usage help\n'
}

main() {
    local failures=0
    test_version     || failures=$((failures + 1))
    test_imports     || failures=$((failures + 1))
    test_cli_commands || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
