#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="sweagent"
TMP_WORK=""

cleanup() {
    if [[ -n "${TMP_WORK}" ]]; then
        rm -rf "${TMP_WORK}"
    fi
}
trap cleanup EXIT

test_binary_and_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$(python3 -c 'from importlib.metadata import version; print(version("sweagent"))' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sweagent version query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_merge_predictions() {
    local work output rc merged

    work="$(mktemp -d)"
    TMP_WORK="${work}"
    mkdir -p "${work}/preds"
    merged="${work}/merged.json"

    cat > "${work}/preds/instance-one.pred" <<'JSON'
{"instance_id": "instance-one", "model_patch": "diff --git a/a b/a\n"}
JSON
    cat > "${work}/preds/instance-two.pred" <<'JSON'
{"instance_id": "instance-two", "model_patch": "diff --git a/b b/b\n"}
JSON

    if output="$("${BINARY}" merge-preds "${work}/preds" --output "${merged}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: merge-preds exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${merged}" ]]; then
        printf 'FAIL: merge-preds did not write output file: %s\n' "${merged}" >&2
        return 1
    fi

    if output="$(python3 - "${merged}" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    data = json.load(handle)

expected = {
    "instance-one": "diff --git a/a b/a\n",
    "instance-two": "diff --git a/b b/b\n",
}
if set(data.keys()) != set(expected.keys()):
    raise SystemExit(f"unexpected instance ids: {sorted(data.keys())}")
for instance_id, patch in expected.items():
    actual = data[instance_id].get("model_patch")
    if actual != patch:
        raise SystemExit(
            f"unexpected model_patch for {instance_id}: expected=<{patch!r}> actual=<{actual!r}>"
        )
print("merged predictions verified")
PY
    )"; then
        :
    else
        rc=$?
        printf 'FAIL: merged predictions validation exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    printf 'PASS: merge-preds wrote verified predictions to %s\n' "${merged}"
}

main() {
    local failures=0

    if ! test_binary_and_version; then
        failures=$((failures + 1))
    fi
    if ! test_merge_predictions; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
