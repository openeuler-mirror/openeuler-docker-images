#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

export VSAG_SUPPRESS_INIT_BANNER=1
export VSAG_LOG_LEVEL=off

PYTHON_BIN="python3"
WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_pyvsag_version() {
    local output rc

    if ! command -v "${PYTHON_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in runtime image\n' >&2
        return 1
    fi

    if output="$("${PYTHON_BIN}" -c 'import pyvsag; print(pyvsag.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: importing pyvsag failed (rc=%s): %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: pyvsag version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact pyvsag version: %s\n' "${output}"
}

test_cpp_installation() {
    if [[ ! -f /usr/local/include/vsag/vsag.h ]]; then
        printf 'FAIL: vsag header /usr/local/include/vsag/vsag.h not found\n' >&2
        return 1
    fi

    if ! ls /usr/local/lib/libvsag.so* >/dev/null 2>&1; then
        printf 'FAIL: libvsag shared library not found under /usr/local/lib\n' >&2
        return 1
    fi

    printf 'PASS: vsag headers and shared library are installed\n'
}

test_hgraph_search_and_roundtrip() {
    local out rc

    if ! WORKDIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    fi

    if out="$(VSAG_TEST_WORKDIR="${WORKDIR}" "${PYTHON_BIN}" - <<'PY' 2>&1
import json
import os

import numpy as np
import pyvsag

dim = 16
num_elements = 200
rng = np.random.default_rng(47)
ids = np.arange(num_elements, dtype=np.int64)
data = rng.random((num_elements, dim), dtype=np.float32)

params = json.dumps({
    "dtype": "float32",
    "metric_type": "l2",
    "dim": dim,
    "index_param": {
        "base_quantization_type": "fp32",
        "max_degree": 16,
        "ef_construction": 100,
        "alpha": 1.2,
    },
})

index = pyvsag.Index("hgraph", params)
index.build(vectors=data, ids=ids, num_elements=num_elements, dim=dim)

assert int(index.get_num_elements()) == num_elements, index.get_num_elements()
assert index.check_id_exist(0), "id 0 should exist"
assert not index.check_id_exist(num_elements + 1234), "unexpected id exists"

query = data[0]
search_params = json.dumps({"hgraph": {"ef_search": 50}})
result_ids, result_dists = index.knn_search(
    vector=query, k=5, parameters=search_params
)
assert len(result_ids) == 5, result_ids
assert len(result_dists) == 5, result_dists
assert int(result_ids[0]) == 0, result_ids
assert float(result_dists[0]) <= 1e-4, result_dists

candidate_ids = np.array([0, 1], dtype=np.int64)
dists = index.calc_distances_by_id(query, candidate_ids)
assert len(dists) == 2, dists
assert float(dists[0]) <= 1e-4, dists
assert float(dists[1]) > float(dists[0]), dists

index_path = os.path.join(os.environ["VSAG_TEST_WORKDIR"], "index.vsag")
index.save(index_path)
assert os.path.isfile(index_path), "saved index file missing"
assert os.path.getsize(index_path) > 0, "saved index file is empty"

loaded = pyvsag.Index("hgraph", params)
loaded.load(index_path)
assert int(loaded.get_num_elements()) == num_elements, loaded.get_num_elements()
loaded_ids, loaded_dists = loaded.knn_search(
    vector=query, k=5, parameters=search_params
)
assert int(loaded_ids[0]) == 0, loaded_ids
assert float(loaded_dists[0]) <= 1e-4, loaded_dists

print("OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: pyvsag HGraph build/search/save/load failed (rc=%s): %s\n' \
            "${rc}" "${out}" >&2
        return 1
    fi

    if [[ "${out}" != "OK" ]]; then
        printf 'FAIL: unexpected functional output: <%s>\n' "${out}" >&2
        return 1
    fi

    printf 'PASS: pyvsag HGraph build, search, distance lookup and save/load\n'
}

main() {
    local failures=0

    if ! test_pyvsag_version; then
        failures=$((failures + 1))
    fi
    if ! test_cpp_installation; then
        failures=$((failures + 1))
    fi
    if ! test_hgraph_search_and_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
