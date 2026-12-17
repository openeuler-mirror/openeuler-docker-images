#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="scikit-learn"
PYTHON_BIN="/opt/venv/bin/python3"

if [ ! -x "${PYTHON_BIN}" ]; then
    printf 'FAIL: runtime python not found or not executable: %s\n' "${PYTHON_BIN}" >&2
    exit 1
fi

ERR_FILE="$(mktemp)"
trap 'rm -f "${ERR_FILE}"' EXIT

run_python() {
    local out rc

    if out="$("${PYTHON_BIN}" - 2>"${ERR_FILE}")"; then
        printf '%s' "${out}"
        return 0
    else
        rc=$?
        printf '%s\n' "$(cat "${ERR_FILE}")" >&2
        return "${rc}"
    fi
}

test_version() {
    local output rc

    if output="$("${PYTHON_BIN}" -c "import sklearn; print(sklearn.__version__)" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_linear_regression() {
    local output rc

    if output="$(run_python <<'PY'
import numpy as np
from sklearn.linear_model import LinearRegression

X = np.array([[0.0], [1.0], [2.0], [3.0], [4.0]])
y = 2.0 * X[:, 0] + 1.0
model = LinearRegression().fit(X, y)
pred = model.predict(np.array([[5.0], [10.0]]))

if not np.allclose(model.coef_, [2.0], atol=1e-9):
    raise SystemExit(f"unexpected coefficient: {model.coef_}")
if not np.allclose(model.intercept_, 1.0, atol=1e-9):
    raise SystemExit(f"unexpected intercept: {model.intercept_}")
if not np.allclose(pred, [11.0, 21.0], atol=1e-9):
    raise SystemExit(f"unexpected predictions: {pred}")
print("PASS: LinearRegression fit/predict verified")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: LinearRegression fit/predict exited %s\n' "${rc}" >&2
        return 1
    fi

    if [[ "${output}" != "PASS: LinearRegression fit/predict verified" ]]; then
        printf 'FAIL: unexpected LinearRegression output: %s\n' "${output}" >&2
        return 1
    fi

    printf '%s\n' "${output}"
}

test_knn_classifier() {
    local output rc

    if output="$(run_python <<'PY'
from sklearn.neighbors import KNeighborsClassifier

X = [[0.0, 0.0], [0.0, 1.0], [1.0, 0.0], [1.0, 1.0]]
y = [0, 0, 1, 1]
clf = KNeighborsClassifier(n_neighbors=3).fit(X, y)
pred = clf.predict([[0.1, 0.1], [0.9, 0.9]])

if list(pred) != [0, 1]:
    raise SystemExit(f"unexpected predictions: {pred}")
print("PASS: KNeighborsClassifier fit/predict verified")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: KNeighborsClassifier fit/predict exited %s\n' "${rc}" >&2
        return 1
    fi

    if [[ "${output}" != "PASS: KNeighborsClassifier fit/predict verified" ]]; then
        printf 'FAIL: unexpected KNeighborsClassifier output: %s\n' "${output}" >&2
        return 1
    fi

    printf '%s\n' "${output}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_linear_regression; then
        failures=$((failures + 1))
    fi
    if ! test_knn_classifier; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
