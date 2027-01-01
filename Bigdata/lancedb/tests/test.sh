#!/bin/bash
# KunpengTest functional test for lancedb.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# lancedb is an embedded/serverless vector database shipped as a Python
# distribution (pip install lancedb). The image has no long-running daemon; it
# provides the `python3` interpreter. The functional case exercises the core
# data path: connect -> create table (write) -> vector similarity search (read).

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

lancedb_version() {
    python3 -c "import importlib.metadata as m; print(m.version('lancedb'))" 2>&1 || true
}

lancedb_core() {
    local dbpath="$1"
    python3 - "${dbpath}" <<'PY'
import json
import sys

import lancedb

db = lancedb.connect(sys.argv[1])
db.create_table(
    "items",
    data=[
        {"vector": [3.1, 4.1], "item": "foo", "price": 10.0},
        {"vector": [5.9, 26.5], "item": "bar", "price": 20.0},
    ],
)
tbl = db.open_table("items")
results = tbl.search([3.1, 4.1]).limit(2).to_list()
print(json.dumps({"n": len(results), "items": [r["item"] for r in results]}))
PY
}

test_version() {
    local out
    out="$(lancedb_version)"
    if [ "${out}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: lancedb package metadata reports exact version ${EXPECTED_VERSION}"
        return 0
    fi
    echo "FAIL: expected lancedb version '${EXPECTED_VERSION}', got '${out}'"
    return 1
}

test_core_vector_search() {
    local out
    WORKDIR="$(mktemp -d)"
    out="$(lancedb_core "${WORKDIR}" 2>"${WORKDIR}/stderr.log" || true)"
    if [ "${out}" = '{"n": 2, "items": ["foo", "bar"]}' ]; then
        echo "PASS: lancedb create-table and vector similarity search core path"
        return 0
    fi
    echo "FAIL: unexpected lancedb core output: ${out}"
    if [ -s "${WORKDIR}/stderr.log" ]; then
        echo "  stderr: $(tr '\n' ' ' < "${WORKDIR}/stderr.log" | cut -c1-300)"
    fi
    return 1
}

main() {
    local failures=0
    test_version            || failures=$((failures + 1))
    test_core_vector_search || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
