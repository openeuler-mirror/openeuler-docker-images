#!/bin/bash

if [ -z "${EXPECTED_VERSION:-}" ]; then
    printf 'FAIL: EXPECTED_VERSION is required\n' >&2
    exit 1
fi

PYTHON="python3"

require_python() {
    if ! command -v "${PYTHON}" >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in PATH\n' >&2
        return 1
    fi
    printf 'PASS: python3 available at %s\n' "$(command -v "${PYTHON}")"
}

test_version() {
    local output rc

    if output="$("${PYTHON}" - <<'PY'
import importlib.metadata

print(importlib.metadata.version("scanpy"))
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: scanpy version lookup exited %s\n' "${rc}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: scanpy version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact scanpy version: %s\n' "${output}"
}

test_core_analysis() {
    local output rc

    if output="$("${PYTHON}" - <<'PY'
import numpy as np
import scanpy as sc

counts = np.array(
    [
        [3, 3, 3, 6, 6],
        [1, 1, 1, 2, 2],
        [1, 22, 1, 2, 2],
    ],
    dtype=np.float32,
)
adata = sc.AnnData(counts.copy())
adata.obs_names = ["cell0", "cell1", "cell2"]
adata.var_names = ["gene0", "gene1", "gene2", "gene3", "gene4"]

expected = counts.astype(np.float64)
expected = expected / expected.sum(axis=1, keepdims=True)

normalized = sc.pp.normalize_total(adata, target_sum=1, out=True).normalized
normalized = np.asarray(normalized, dtype=np.float64)
if normalized.shape != counts.shape:
    raise SystemExit(
        f"normalize_total shape mismatch: {normalized.shape} != {counts.shape}"
    )
if not np.allclose(normalized, expected, rtol=1e-5, atol=1e-7):
    raise SystemExit(f"normalize_total value mismatch:\n{normalized!r}\n!=\n{expected!r}")

adata.X = normalized
sc.pp.log1p(adata)
logged = np.asarray(adata.X, dtype=np.float64)
if not np.allclose(logged, np.log1p(expected), rtol=1e-5, atol=1e-7):
    raise SystemExit(f"log1p value mismatch:\n{logged!r}\n!=\n{np.log1p(expected)!r}")

sc.tl.pca(adata, n_comps=2, svd_solver="arpack", mask=None)
x_pca = np.asarray(adata.obsm["X_pca"])
pcs = np.asarray(adata.varm["PCs"])
ratio = np.asarray(adata.uns["pca"]["variance_ratio"])
if x_pca.shape != (3, 2):
    raise SystemExit(f"X_pca shape mismatch: {x_pca.shape} != (3, 2)")
if pcs.shape != (5, 2):
    raise SystemExit(f"PCs shape mismatch: {pcs.shape} != (5, 2)")
if ratio.shape != (2,):
    raise SystemExit(f"variance_ratio shape mismatch: {ratio.shape} != (2,)")
if not np.all(np.isfinite(x_pca)) or not np.all(np.isfinite(pcs)):
    raise SystemExit("PCA produced non-finite coordinates or loadings")
if ratio.sum() > 1.0 + 1e-5:
    raise SystemExit(f"variance_ratio sum exceeds 1: {ratio.sum()}")

print(
    "PASS: core analysis normalize_total -> log1p -> PCA "
    f"(X_pca={x_pca.shape}, PCs={pcs.shape}, variance_ratio_sum={ratio.sum():.6f})"
)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: core analysis exited %s\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    printf '%s\n' "${output}"
}

test_io_roundtrip() {
    local output rc

    if output="$("${PYTHON}" - <<'PY'
import os
import tempfile

import numpy as np
import scanpy as sc

adata = sc.AnnData(np.array([[1.0, 2.0], [3.0, 4.0]], dtype=np.float32))
adata.obs_names = ["cell0", "cell1"]
adata.var_names = ["gene0", "gene1"]
adata.obs["group"] = ["a", "b"]

with tempfile.TemporaryDirectory(prefix="scanpy-io-") as tmpdir:
    path = os.path.join(tmpdir, "roundtrip.h5ad")
    sc.write(path, adata)
    if not os.path.isfile(path) or os.path.getsize(path) == 0:
        raise SystemExit(f"sc.write did not create a non-empty file: {path}")

    loaded = sc.read_h5ad(path)
    if loaded.shape != adata.shape:
        raise SystemExit(f"roundtrip shape mismatch: {loaded.shape} != {adata.shape}")
    if list(loaded.obs_names) != list(adata.obs_names):
        raise SystemExit(f"roundtrip obs_names mismatch: {list(loaded.obs_names)}")
    if list(loaded.var_names) != list(adata.var_names):
        raise SystemExit(f"roundtrip var_names mismatch: {list(loaded.var_names)}")
    if not np.allclose(np.asarray(loaded.X), np.asarray(adata.X)):
        raise SystemExit("roundtrip X matrix mismatch")
    if list(loaded.obs["group"]) != ["a", "b"]:
        raise SystemExit(f"roundtrip obs column mismatch: {list(loaded.obs['group'])}")

print(f"PASS: h5ad write/read roundtrip (shape={loaded.shape}, X and obs preserved)")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: h5ad roundtrip exited %s\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    printf '%s\n' "${output}"
}

main() {
    local failures=0

    if ! require_python; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_analysis; then
        failures=$((failures + 1))
    fi
    if ! test_io_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
