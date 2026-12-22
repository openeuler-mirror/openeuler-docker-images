#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Functional test for the openEuler openxla source-environment image.
# The image carries the XLA source tree checked out at the pinned upstream
# commit, a Bazelisk/Bazel launcher, and the CPU backend preconfigured through
# configure.py. There is no installed XLA binary or long-running service, so
# the test verifies the exact source commit, the source layout, and the real
# configure.py behavior for CPU, GCC, and invalid backend inputs.

set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

XLA_SRC="/xla/xla"
BAZELRC="${XLA_SRC}/xla_configure.bazelrc"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

bazelrc_has_cpu_config() {
    local f

    [[ -f "${BAZELRC}" ]] || return 1

    for f in \
        'build --build_tag_filters -no_oss,-gpu' \
        'build --test_tag_filters -no_oss,-gpu' \
        'test --build_tag_filters -no_oss,-gpu' \
        'test --test_tag_filters -no_oss,-gpu' \
        'build --copt -Wno-sign-compare'; do
        if ! grep -Fxq "${f}" "${BAZELRC}"; then
            return 1
        fi
    done

    if ! grep -Eq '^build --action_env PYTHON_BIN_PATH=.+$' "${BAZELRC}"; then
        return 1
    fi
    if ! grep -Eq '^build --python_path .+$' "${BAZELRC}"; then
        return 1
    fi
    return 0
}

test_version() {
    local out full objtype expected_lc resolved

    if ! out="$(git -C "${XLA_SRC}" rev-parse --is-inside-work-tree 2>&1)"; then
        printf 'FAIL: %s is not a git work tree: %s\n' "${XLA_SRC}" "${out}" >&2
        return 1
    fi
    if [[ "${out}" != "true" ]]; then
        printf 'FAIL: %s is not a git work tree: %s\n' "${XLA_SRC}" "${out}" >&2
        return 1
    fi

    if ! full="$(git -C "${XLA_SRC}" rev-parse HEAD 2>&1)"; then
        printf 'FAIL: cannot read HEAD of %s: %s\n' "${XLA_SRC}" "${full}" >&2
        return 1
    fi
    if ! [[ "${full}" =~ ^[0-9a-f]{40}$ ]]; then
        printf 'FAIL: HEAD is not a full 40-hex commit: <%s>\n' "${full}" >&2
        return 1
    fi

    if ! objtype="$(git -C "${XLA_SRC}" cat-file -t "${full}" 2>&1)"; then
        printf 'FAIL: cannot inspect HEAD object %s: %s\n' "${full}" "${objtype}" >&2
        return 1
    fi
    if [[ "${objtype}" != "commit" ]]; then
        printf 'FAIL: HEAD object %s is not a commit: <%s>\n' "${full}" "${objtype}" >&2
        return 1
    fi

    expected_lc="${EXPECTED_VERSION,,}"
    if ! resolved="$(git -C "${XLA_SRC}" rev-parse --verify --quiet "${expected_lc}^{commit}" 2>&1)"; then
        printf 'FAIL: EXPECTED_VERSION <%s> does not resolve to a commit in %s: %s\n' \
            "${EXPECTED_VERSION}" "${XLA_SRC}" "${resolved}" >&2
        return 1
    fi
    if [[ "${resolved}" != "${full}" ]]; then
        printf 'FAIL: version mismatch: EXPECTED_VERSION=<%s> resolves to <%s>, HEAD=<%s>\n' \
            "${EXPECTED_VERSION}" "${resolved}" "${full}" >&2
        return 1
    fi

    printf 'PASS: XLA source HEAD matches exact commit %s (EXPECTED_VERSION=%s)\n' \
        "${full}" "${EXPECTED_VERSION}"
    return 0
}

test_source_layout() {
    local f missing=""

    for f in MODULE.bazel .bazelrc .bazelversion configure.py \
             build_tools/configure/configure.py xla/BUILD; do
        if [[ ! -e "${XLA_SRC}/${f}" ]]; then
            missing="${missing} ${f}"
        fi
    done
    if [[ -n "${missing}" ]]; then
        printf 'FAIL: XLA source tree is missing required files:%s\n' "${missing}" >&2
        return 1
    fi

    if ! grep -Fxq 'try-import %workspace%/xla_configure.bazelrc' "${XLA_SRC}/.bazelrc"; then
        printf 'FAIL: %s/.bazelrc does not import xla_configure.bazelrc\n' "${XLA_SRC}" >&2
        return 1
    fi

    printf 'PASS: XLA source layout and bazelrc import are present\n'
    return 0
}

test_pinned_bazel_version() {
    local expected_bazel="8.8.2"
    local file_version

    if [[ "${USE_BAZEL_VERSION:-}" != "${expected_bazel}" ]]; then
        printf 'FAIL: USE_BAZEL_VERSION is <%s>, expected <%s>\n' \
            "${USE_BAZEL_VERSION:-}" "${expected_bazel}" >&2
        return 1
    fi

    if [[ ! -r "${XLA_SRC}/.bazelversion" ]]; then
        printf 'FAIL: %s/.bazelversion is missing or unreadable\n' "${XLA_SRC}" >&2
        return 1
    fi

    file_version="$(<"${XLA_SRC}/.bazelversion")"
    if [[ "${file_version}" != "${expected_bazel}" ]]; then
        printf 'FAIL: .bazelversion contains <%s>, expected <%s>\n' \
            "${file_version}" "${expected_bazel}" >&2
        return 1
    fi

    printf 'PASS: pinned Bazel version %s is set in USE_BAZEL_VERSION and .bazelversion\n' \
        "${expected_bazel}"
    return 0
}

test_configured_bazelrc() {
    if ! bazelrc_has_cpu_config; then
        printf 'FAIL: %s is missing the expected CPU backend Bazel configuration\n' \
            "${BAZELRC}" >&2
        return 1
    fi

    printf 'PASS: xla_configure.bazelrc contains the CPU backend configuration\n'
    return 0
}

test_configure_cpu() {
    local out rc py_path line

    if out="$(cd "${XLA_SRC}" && python3 ./configure.py --backend=CPU 2>&1)"; then
        :
    else
        rc=$?
        line="${out//$'\n'/ }"
        printf 'FAIL: configure.py --backend=CPU exited %s: %s\n' \
            "${rc}" "${line:0:300}" >&2
        return 1
    fi

    if ! bazelrc_has_cpu_config; then
        printf 'FAIL: configure.py --backend=CPU did not generate the expected CPU configuration in %s\n' \
            "${BAZELRC}" >&2
        return 1
    fi

    py_path="$(grep -m1 '^build --python_path ' "${BAZELRC}")"
    py_path="${py_path#build --python_path }"
    if [[ -z "${py_path}" || ! -x "${py_path}" ]]; then
        printf 'FAIL: generated python_path is not an executable: <%s>\n' "${py_path}" >&2
        return 1
    fi

    printf 'PASS: configure.py --backend=CPU regenerated CPU Bazel configuration with python path %s\n' \
        "${py_path}"
    return 0
}

test_configure_gcc() {
    local out rc line gcc_path

    if out="$(cd "${XLA_SRC}" && python3 ./configure.py --backend=CPU --host_compiler=GCC 2>&1)"; then
        :
    else
        rc=$?
        line="${out//$'\n'/ }"
        printf 'FAIL: configure.py --backend=CPU --host_compiler=GCC exited %s: %s\n' \
            "${rc}" "${line:0:300}" >&2
        return 1
    fi

    if ! grep -Eq '^build --action_env GCC_HOST_COMPILER_PATH=.+$' "${BAZELRC}"; then
        printf 'FAIL: GCC host compiler configuration is missing GCC_HOST_COMPILER_PATH in %s\n' \
            "${BAZELRC}" >&2
        return 1
    fi

    gcc_path="$(grep -m1 '^build --action_env GCC_HOST_COMPILER_PATH=' "${BAZELRC}")"
    gcc_path="${gcc_path#build --action_env GCC_HOST_COMPILER_PATH=}"
    if [[ -z "${gcc_path}" || ! -x "${gcc_path}" ]]; then
        printf 'FAIL: discovered GCC path is not executable: <%s>\n' "${gcc_path}" >&2
        return 1
    fi

    if grep -Fxq 'build --config clang_local' "${BAZELRC}"; then
        printf 'FAIL: GCC host compiler configuration unexpectedly contains clang_local\n' >&2
        return 1
    fi

    if ! grep -Fxq 'build --build_tag_filters -no_oss,-gpu' "${BAZELRC}"; then
        printf 'FAIL: GCC host compiler configuration lost the CPU -gpu tag filter\n' >&2
        return 1
    fi

    printf 'PASS: configure.py --backend=CPU --host_compiler=GCC detected %s and wrote GCC configuration\n' \
        "${gcc_path}"
    return 0
}

test_reject_invalid_backend() {
    local out rc line

    if out="$(cd "${XLA_SRC}" && python3 ./configure.py --backend=INVALID_BACKEND 2>&1)"; then
        printf 'FAIL: configure.py accepted invalid backend and exited 0\n' >&2
        return 1
    else
        rc=$?
    fi

    line="${out//$'\n'/ }"
    if [[ "${out}" != *INVALID_BACKEND* ]]; then
        printf 'FAIL: invalid backend rejection lacked diagnostic (exit %s): %s\n' \
            "${rc}" "${line:0:300}" >&2
        return 1
    fi

    printf 'PASS: configure.py rejected invalid backend with exit %s\n' "${rc}"
    return 0
}

test_toolchain_present() {
    local cmd missing="" bazel_target

    for cmd in gcc g++ make cmake python3 git java bazelisk bazel; do
        if ! command -v "${cmd}" >/dev/null 2>&1; then
            missing="${missing} ${cmd}"
        fi
    done
    if [[ -n "${missing}" ]]; then
        printf 'FAIL: required toolchain command(s) missing:%s\n' "${missing}" >&2
        return 1
    fi

    if [[ ! -x /usr/local/bin/bazelisk ]]; then
        printf 'FAIL: /usr/local/bin/bazelisk is missing or not executable\n' >&2
        return 1
    fi
    bazel_target="$(readlink -f /usr/local/bin/bazel 2>&1)"
    if [[ "${bazel_target}" != "/usr/local/bin/bazelisk" ]]; then
        printf 'FAIL: /usr/local/bin/bazel resolves to <%s>, expected </usr/local/bin/bazelisk>\n' \
            "${bazel_target}" >&2
        return 1
    fi

    printf 'PASS: build toolchain, Java and bazelisk/bazel launcher are present\n'
    return 0
}

test_bazelisk_launcher() {
    local stub out_file pid rc i marker="stub-bazel-executed"
    local timeout_ticks=100

    WORK_DIR="$(mktemp -d)"
    stub="${WORK_DIR}/local-bazel"
    out_file="${WORK_DIR}/bazelisk.out"

    printf '#!/bin/bash\nprintf "%%s\\n" "%s"\nexit 0\n' "${marker}" > "${stub}"
    chmod +x "${stub}"

    (
        cd "${WORK_DIR}" || exit 1
        USE_BAZEL_VERSION="${stub}" BAZELISK_HOME="${WORK_DIR}/bazelisk-home" \
            bazelisk version >"${out_file}" 2>&1
    ) &
    pid=$!

    for ((i = 0; i < timeout_ticks; i++)); do
        if ! kill -0 "${pid}" 2>/dev/null; then
            break
        fi
        sleep 0.1
    done

    if kill -0 "${pid}" 2>/dev/null; then
        kill -9 "${pid}" 2>/dev/null
        wait "${pid}" 2>/dev/null
        printf 'FAIL: bazelisk launcher did not finish within 10s\n' >&2
        return 1
    fi

    if wait "${pid}"; then
        rc=0
    else
        rc=$?
    fi

    if (( rc != 0 )); then
        printf 'FAIL: bazelisk launcher exited %s: %s\n' \
            "${rc}" "$(tr '\n' ' ' < "${out_file}")" >&2
        return 1
    fi

    if ! grep -Fq 'Bazelisk version:' "${out_file}"; then
        printf 'FAIL: bazelisk launcher did not report its version: %s\n' \
            "$(tr '\n' ' ' < "${out_file}")" >&2
        return 1
    fi

    if ! grep -Fq "${marker}" "${out_file}"; then
        printf 'FAIL: bazelisk launcher did not execute the local Bazel binary: %s\n' \
            "$(tr '\n' ' ' < "${out_file}")" >&2
        return 1
    fi

    printf 'PASS: bazelisk launcher runs and dispatches to the selected Bazel binary\n'
    return 0
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_source_layout; then
        failures=$((failures + 1))
    fi
    if ! test_pinned_bazel_version; then
        failures=$((failures + 1))
    fi
    if ! test_configured_bazelrc; then
        failures=$((failures + 1))
    fi
    if ! test_configure_cpu; then
        failures=$((failures + 1))
    fi
    if ! test_configure_gcc; then
        failures=$((failures + 1))
    fi
    if ! test_reject_invalid_backend; then
        failures=$((failures + 1))
    fi
    if ! test_toolchain_present; then
        failures=$((failures + 1))
    fi
    if ! test_bazelisk_launcher; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
