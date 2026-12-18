#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Functional test for the openEuler xla development image.
# CI runs this script inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest (also the working
# directory). Injected env vars: EXPECTED_VERSION, DOCKER_NAMESPACE,
# DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# Version note: this image contains the XLA source tree checked out at the
# upstream commit selected by the Dockerfile (git checkout ${VERSION}) and
# configured for the CPU backend. It does not install a built XLA binary or
# expose a semantic version command. Version evidence is therefore upstream
# only: the pipeline verifies the checked-out commit against the upstream
# tag/commit evidence, while this script verifies that the checkout is a valid
# immutable commit and reports its SHA. If EXPECTED_VERSION is itself a commit
# prefix, it is compared against HEAD.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

XLA_SRC="/xla/xla"
BAZELRC="${XLA_SRC}/xla_configure.bazelrc"
WORK_DIR=""

cleanup() {
    if [ -n "${WORK_DIR}" ] && [ -d "${WORK_DIR}" ]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

bazelrc_has_cpu_config() {
    [ -f "${BAZELRC}" ] || return 1
    grep -Fxq 'build --build_tag_filters -no_oss,-gpu' "${BAZELRC}" || return 1
    grep -Fxq 'build --test_tag_filters -no_oss,-gpu' "${BAZELRC}" || return 1
    grep -Fxq 'test --build_tag_filters -no_oss,-gpu' "${BAZELRC}" || return 1
    grep -Fxq 'test --test_tag_filters -no_oss,-gpu' "${BAZELRC}" || return 1
    grep -Fxq 'build --copt -Wno-sign-compare' "${BAZELRC}" || return 1
    grep -Eq '^build --action_env PYTHON_BIN_PATH=.+$' "${BAZELRC}" || return 1
    grep -Eq '^build --python_path .+$' "${BAZELRC}" || return 1
    return 0
}

test_source_checkout() {
    local inside commit objtype missing f expected_lc

    inside="$(git -C "${XLA_SRC}" rev-parse --is-inside-work-tree 2>&1 || true)"
    if [ "${inside}" != "true" ]; then
        printf 'FAIL: %s is not a git work tree: %s\n' "${XLA_SRC}" "${inside}"
        return 1
    fi

    commit="$(git -C "${XLA_SRC}" rev-parse HEAD 2>&1 || true)"
    if ! [[ "${commit}" =~ ^[0-9a-fA-F]{40}$ ]]; then
        printf 'FAIL: git HEAD is not a full 40-hex commit: %s\n' "${commit}"
        return 1
    fi

    objtype="$(git -C "${XLA_SRC}" cat-file -t "${commit}" 2>&1 || true)"
    if [ "${objtype}" != "commit" ]; then
        printf 'FAIL: git object %s is not a commit: %s\n' "${commit}" "${objtype}"
        return 1
    fi

    missing=""
    for f in MODULE.bazel .bazelrc configure.py \
             build_tools/configure/configure.py xla/BUILD; do
        [ -e "${XLA_SRC}/${f}" ] || missing="${missing} ${f}"
    done
    if [ -n "${missing}" ]; then
        printf 'FAIL: XLA source tree is missing required files:%s\n' "${missing}"
        return 1
    fi

    expected_lc="$(printf '%s' "${EXPECTED_VERSION}" | tr 'A-F' 'a-f')"
    if [[ "${expected_lc}" =~ ^[0-9a-f]{7,40}$ ]]; then
        case "${commit}" in
            "${expected_lc}"*) ;;
            *)
                printf 'FAIL: git HEAD %s does not match EXPECTED_VERSION commit prefix %s\n' \
                    "${commit}" "${EXPECTED_VERSION}"
                return 1
                ;;
        esac
    fi

    printf 'PASS: XLA source checkout at commit %s with required build files (version evidence: upstream commit)\n' "${commit}"
    return 0
}

test_configured_bazelrc() {
    if ! grep -Fxq 'try-import %workspace%/xla_configure.bazelrc' "${XLA_SRC}/.bazelrc" 2>/dev/null; then
        printf 'FAIL: %s/.bazelrc does not import xla_configure.bazelrc\n' "${XLA_SRC}"
        return 1
    fi
    if bazelrc_has_cpu_config; then
        printf 'PASS: xla_configure.bazelrc contains the CPU backend Bazel configuration\n'
        return 0
    fi
    printf 'FAIL: %s is missing the expected CPU backend Bazel configuration\n' "${BAZELRC}"
    return 1
}

test_configure_rerun() {
    local out rc diag

    out="$(cd "${XLA_SRC}" && python3 ./configure.py --backend=CPU 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        diag="${out//$'\n'/ }"
        diag="${diag:0:300}"
        printf 'FAIL: configure.py --backend=CPU exited %s: %s\n' "${rc}" "${diag}"
        return 1
    fi
    if bazelrc_has_cpu_config; then
        printf 'PASS: configure.py --backend=CPU regenerated the CPU backend Bazel configuration\n'
        return 0
    fi
    printf 'FAIL: configure.py --backend=CPU did not generate the expected CPU Bazel configuration in %s\n' "${BAZELRC}"
    return 1
}

test_toolchain() {
    local out rc bazel_target

    WORK_DIR="$(mktemp -d)"

    if ! gcc --version >/dev/null 2>&1; then
        printf 'FAIL: gcc is not available in the image\n' >&2
        return 1
    fi

    printf '#include <iostream>\nint main() { std::cout << "xla-toolchain-ok\\n"; return 0; }\n' \
        > "${WORK_DIR}/hello.cc"
    if ! g++ -std=c++17 "${WORK_DIR}/hello.cc" -o "${WORK_DIR}/hello" 2>"${WORK_DIR}/gxx.err"; then
        printf 'FAIL: g++ failed to compile a trivial C++ program: %s\n' \
            "$(tr '\n' ' ' < "${WORK_DIR}/gxx.err")" >&2
        return 1
    fi
    out="$("${WORK_DIR}/hello" 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ] || [ "${out}" != "xla-toolchain-ok" ]; then
        printf 'FAIL: compiled C++ program exited %s with output <%s>\n' \
            "${rc}" "${out}" >&2
        return 1
    fi

    if ! cmake --version >/dev/null 2>&1; then
        printf 'FAIL: cmake is not available in the image\n' >&2
        return 1
    fi
    if ! python3 --version >/dev/null 2>&1; then
        printf 'FAIL: python3 is not available in the image\n' >&2
        return 1
    fi
    if ! java -version >/dev/null 2>&1; then
        printf 'FAIL: java is not available in the image\n' >&2
        return 1
    fi
    if [ ! -x /usr/local/bin/bazelisk ]; then
        printf 'FAIL: /usr/local/bin/bazelisk is missing or not executable\n' >&2
        return 1
    fi
    if [ ! -x /usr/local/bin/bazel ]; then
        printf 'FAIL: /usr/local/bin/bazel is missing or not executable\n' >&2
        return 1
    fi
    bazel_target="$(readlink -f /usr/local/bin/bazel 2>&1)"
    if [ "${bazel_target}" != "/usr/local/bin/bazelisk" ]; then
        printf 'FAIL: /usr/local/bin/bazel resolves to <%s>, expected </usr/local/bin/bazelisk>\n' \
            "${bazel_target}" >&2
        return 1
    fi

    printf 'PASS: installed build toolchain (gcc, g++, cmake, python3, java, bazelisk/bazel) is functional\n'
    return 0
}

main() {
    local failures=0

    test_source_checkout   || failures=$((failures + 1))
    test_configured_bazelrc || failures=$((failures + 1))
    test_configure_rerun   || failures=$((failures + 1))
    test_toolchain         || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
