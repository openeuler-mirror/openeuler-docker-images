#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local output rc

    if ! command -v playwright >/dev/null 2>&1; then
        fail "binary not found: playwright"
        return 1
    fi

    if output="$(playwright --version 2>&1)"; then
        :
    else
        rc=$?
        fail "playwright --version exited ${rc}: ${output}"
        return 1
    fi

    local actual_version
    if [[ "${output}" == Version\ * ]]; then
        actual_version="${output#Version }"
    else
        fail "unexpected version output format: ${output}"
        return 1
    fi

    if [[ "${actual_version}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${actual_version}>"
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual_version}"
}

test_browser_launch() {
    local output rc

    WORK_DIR="$(mktemp -d /tmp/playwright-test.XXXXXX)" || {
        fail "cannot create temporary working directory"
        return 1
    }

    cat > "${WORK_DIR}/smoke.js" <<'JS'
const { chromium, firefox } = require('playwright');

(async () => {
  for (const [name, type] of [['chromium', chromium], ['firefox', firefox]]) {
    const browser = await type.launch({ headless: true });
    try {
      const page = await browser.newPage();
      await page.setContent('<html><body><h1 id="title">Playwright</h1></body></html>');
      const title = await page.textContent('#title');
      if (title !== 'Playwright') {
        throw new Error(`${name} title=${title}`);
      }
      console.log(`PASS: ${name} launch`);
    } finally {
      await browser.close();
    }
  }
})().catch(err => {
  console.error(err && err.stack ? err.stack : String(err));
  process.exit(1);
});
JS

    if output="$(cd "${WORK_DIR}" && node smoke.js 2>&1)"; then
        :
    else
        rc=$?
        fail "browser smoke test exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != *"PASS: chromium launch"* || "${output}" != *"PASS: firefox launch"* ]]; then
        fail "browser smoke test did not report success: ${output}"
        return 1
    fi

    printf '%s\n' "${output}"
    printf 'PASS: chromium and firefox launch and render DOM content\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_browser_launch; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
