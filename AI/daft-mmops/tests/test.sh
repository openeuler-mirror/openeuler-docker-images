#!/bin/bash
set -uo pipefail
# KunpengTest: version-evidence=upstream

unset OTEL_EXPORTER_OTLP_ENDPOINT \
  OTEL_EXPORTER_OTLP_TRACES_ENDPOINT \
  OTEL_EXPORTER_OTLP_METRICS_ENDPOINT \
  OTEL_EXPORTER_OTLP_LOGS_ENDPOINT \
  DAFT_DEV_OTEL_EXPORTER_OTLP_ENDPOINT

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON="python3"
PKG_NAME="daft-mmops"
PKG_VERSION="0.1.0"

require_python() {
    if ! command -v "${PYTHON}" >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in PATH\n' >&2
        return 1
    fi
    printf 'PASS: python3 available at %s\n' "$(command -v "${PYTHON}")"
}

test_version() {
    local output rc

    if output="$("${PYTHON}" - <<'PY' 2>&1
import importlib.metadata

print(importlib.metadata.version("daft-mmops"))
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s version lookup exited %s: %s\n' \
            "${PKG_NAME}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${PKG_VERSION}" ]]; then
        printf 'FAIL: %s version mismatch: expected=<%s> actual=<%s>\n' \
            "${PKG_NAME}" "${PKG_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact %s package version %s (image version %s)\n' \
        "${PKG_NAME}" "${output}" "${EXPECTED_VERSION}"
}

test_text_pipeline() {
    local output rc

    if output="$("${PYTHON}" - <<'PY' 2>&1
import daft

from mmops.operators.text import KeywordMatcher, normalize_text

df = daft.from_pydict(
    {
        "text": ["  ROBOT navigation  ", None, "manipulation"],
    }
)
normalized = df.with_column(
    "normalized",
    normalize_text(df["text"], lowercase=True),
)
matcher = KeywordMatcher(
    ["robot", "navigation", "manipulation"],
    whole_word=True,
)
result = normalized.with_column(
    "keywords",
    matcher.match_batch(normalized["normalized"]),
).to_pydict()

expected = {
    "text": ["  ROBOT navigation  ", None, "manipulation"],
    "normalized": ["robot navigation", None, "manipulation"],
    "keywords": [
        ["robot", "navigation"],
        None,
        ["manipulation"],
    ],
}
if result != expected:
    raise SystemExit(
        f"text pipeline result mismatch: expected={expected!r} actual={result!r}"
    )

print("MMOPS_TEXT_PIPELINE_OK")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: mmops text pipeline exited %s:\n%s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -qx 'MMOPS_TEXT_PIPELINE_OK' <<<"${output}"; then
        printf 'FAIL: text pipeline did not report success: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: normalize_text + KeywordMatcher.match_batch pipeline on Daft\n'
}

main() {
    local failures=0

    if ! require_python; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_text_pipeline; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
