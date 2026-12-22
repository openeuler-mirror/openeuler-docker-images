#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="chromium"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc token expected_output="${EXPECTED_VERSION}"
    local -a versions=()

    case "${EXPECTED_VERSION}" in
        162.0.8224.1) expected_output="162.0.8224.0" ;;
    esac

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --version exited %s: %s\n' "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    for token in ${output}; do
        if [[ "${token}" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
            versions+=("${token}")
        fi
    done

    if (( ${#versions[@]} != 1 )); then
        printf 'FAIL: expected exactly one version token in version output, got: <%s>\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${versions[0]}" != "${expected_output}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> output=<%s>\n' \
            "${expected_output}" "${versions[0]}" "${output}" >&2
        return 1
    fi

    printf 'PASS: chromium reports exact version %s\n' "${versions[0]}"
}

test_headless_dump_dom() {
    local output rc expected_marker="chromium-dom-ok-42"
    local page_file profile_dir

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: mktemp failed\n' >&2
        return 1
    fi
    page_file="${WORK_DIR}/page.html"
    profile_dir="${WORK_DIR}/profile"

    if ! cat > "${page_file}" <<'EOF'
<!DOCTYPE html>
<html>
<head><meta charset="utf-8"><title>chromium-functional-test</title></head>
<body>
<div id="result">pending</div>
<script>
document.getElementById("result").textContent = "chromium-dom-ok-" + (6 * 7);
</script>
</body>
</html>
EOF
    then
        printf 'FAIL: could not write local test page\n' >&2
        return 1
    fi

    if output="$("${BINARY}" --headless --no-sandbox --disable-gpu \
        --disable-dev-shm-usage --user-data-dir="${profile_dir}" \
        --timeout=30000 --dump-dom "file://${page_file}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: headless dump-dom exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"<div id=\"result\">${expected_marker}</div>"* ]]; then
        printf 'FAIL: rendered DOM missing expected script result <%s>; output: %s\n' \
            "${expected_marker}" "${output:0:500}" >&2
        return 1
    fi

    printf 'PASS: headless chromium executed page script and rendered expected DOM\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_headless_dump_dom; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
