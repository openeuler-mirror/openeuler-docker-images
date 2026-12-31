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

test_pkgconfig_version() {
    local output rc

    if ! command -v pkg-config >/dev/null 2>&1; then
        printf 'FAIL: pkg-config not found\n' >&2
        return 1
    fi

    if output="$(pkg-config --modversion mpc 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --modversion mpc exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact mpc version from pkg-config: %s\n' "${output}"
}

test_installed_artifacts() {
    local f

    for f in \
        /usr/local/include/mpc.h \
        /usr/local/lib/libmpc.so \
        /usr/local/lib/libmpc.a \
        /usr/local/lib/pkgconfig/mpc.pc \
        /usr/local/share/licenses/mpc/COPYING.LESSER; do
        if [[ ! -e "${f}" ]]; then
            printf 'FAIL: missing artifact: %s\n' "${f}" >&2
            return 1
        fi
    done

    printf 'PASS: installed mpc artifacts present under /usr/local\n'
}

test_core_function() {
    local cflags libs compile_output compile_rc run_output run_rc
    local expected

    WORK_DIR="$(mktemp -d)"

    cat > "${WORK_DIR}/test.c" <<'CEOF'
#include <stdio.h>
#include <mpc.h>

int main(void)
{
  mpc_t z, w, sum, expected;

  mpc_init2(z, 256);
  mpc_init2(w, 256);
  mpc_init2(sum, 256);
  mpc_init2(expected, 256);

  mpc_set_ui_ui(z, 1, 2, MPC_RNDNN);
  mpc_set_ui_ui(w, 3, 4, MPC_RNDNN);
  mpc_add(sum, z, w, MPC_RNDNN);
  mpc_set_ui_ui(expected, 4, 6, MPC_RNDNN);

  printf("%s\n", mpc_get_version());
  printf("%s\n", mpc_cmp(sum, expected) == 0 ? "4 6" : "mismatch");

  mpc_clear(z);
  mpc_clear(w);
  mpc_clear(sum);
  mpc_clear(expected);
  return 0;
}
CEOF

    if ! cflags="$(pkg-config --cflags mpc 2>&1)"; then
        printf 'FAIL: pkg-config --cflags mpc failed: %s\n' "${cflags}" >&2
        return 1
    fi
    if ! libs="$(pkg-config --libs mpc 2>&1)"; then
        printf 'FAIL: pkg-config --libs mpc failed: %s\n' "${libs}" >&2
        return 1
    fi

    if compile_output="$(gcc ${cflags} "${WORK_DIR}/test.c" -o "${WORK_DIR}/test" ${libs} 2>&1)"; then
        :
    else
        compile_rc=$?
        printf 'FAIL: compiling mpc probe exited %s: %s\n' "${compile_rc}" "${compile_output}" >&2
        return 1
    fi

    if run_output="$("${WORK_DIR}/test" 2>&1)"; then
        :
    else
        run_rc=$?
        printf 'FAIL: running mpc probe exited %s: %s\n' "${run_rc}" "${run_output}" >&2
        return 1
    fi

    expected="${EXPECTED_VERSION}"$'\n''4 6'
    if [[ "${run_output}" != "${expected}" ]]; then
        printf 'FAIL: unexpected functional output: expected=<%s> actual=<%s>\n' \
            "${expected}" "${run_output}" >&2
        return 1
    fi

    printf 'PASS: mpc_get_version and mpc_add produced expected output: %s\n' "${run_output}"
}

main() {
    local failures=0

    if ! test_pkgconfig_version; then
        failures=$((failures + 1))
    fi
    if ! test_installed_artifacts; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
